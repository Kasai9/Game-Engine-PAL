with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Game_World;
with Player_Logic;
with Player_Physics;
with Game_Commands;
with Game_Simulation;
with Test_Puzzle_Logic;
with Test_Environment;
with Test_Shadow_Replay;
with Region_Messages;
with Prefab_Registry;

procedure Test_Game_Simulation is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Prefab_Registry.Object_Type;

   Level   : Level_Data.Level_Map;
   World   : Game_World.World_State;
   Player  : Player_Logic.Player_State;
   State   : Game_Simulation.Simulation_State;
   Input   : Game_Commands.Input_State;
   Success : Boolean;
   Error   : Unbounded_String;
   Failed  : Boolean := False;

   procedure Check
     (Condition : Boolean;
      Message   : String)
   is
   begin
      if Condition then
         Put_Line ("PASS: " & Message);
      else
         Put_Line ("FAIL: " & Message);
         Failed := True;
      end if;
   end Check;

   function Find_Entity
     (Kind : Prefab_Registry.Object_Type) return Natural
   is
   begin
      for I in 1 .. Game_World.Entity_Count (World) loop
         if Game_World.Get_Entity
           (World, Game_World.Entity_Id (I)).Kind = Kind
         then
            return I;
         end if;
      end loop;

      return 0;
   end Find_Entity;

   procedure Prepare
     (X, Y : Integer)
   is
   begin
      Game_World.Reset (World);
      Player := (X => X, Y => Y);
      Game_Commands.Clear (Input);
      Game_Simulation.Initialize (State, World, Player);
   end Prepare;

   procedure Advance is
      Pickups : constant Natural :=
        Game_Simulation.Tick (State, World, Player, Input);
      pragma Unreferenced (Pickups);
   begin
      null;
   end Advance;

begin
   Level_Data.Load
     ("tests/game/fixtures/reference_menu.txt", Level, Success, Error);

   if not Success then
      raise Program_Error with
        "Unable to load simulation level: " & To_String (Error);
   end if;

   Game_World.Initialize (World, Level);
   Player_Logic.Spawn (Player, World);
   Game_Simulation.Initialize (State, World, Player);

   Check
     (State.Tick_Count = 0
      and then State.Collected_Total = 0,
      "Simulation starts with zero ticks and collectibles");

   Check
     (State.Physics.Grounded,
      "Simulation initializes player ground state");

   -- Neutral input should leave a grounded player in place.
   declare
      Original_Y : constant Integer := Player.Y;
      Collected  : constant Natural :=
        Game_Simulation.Tick (State, World, Player, Input);
   begin
      Check
        (Player.Y = Original_Y,
         "Neutral input preserves grounded vertical position");

      Check
        (Collected = 0,
         "Neutral spawn tick collects nothing");

      Check
        (State.Tick_Count = 1,
         "Simulation increments its tick counter");
   end;

   -- Horizontal movement follows the input command.
   Prepare (5, 5);
   Input.Right_Held := True;

   declare
      Collected : constant Natural :=
        Game_Simulation.Tick (State, World, Player, Input);
   begin
      Check
        (Player.X = 6 and then Player.Y = 5,
         "Right input moves player one cell");

      Check
        (Collected = 0,
         "Movement through empty space collects nothing");
   end;

   -- Opposing input cancels horizontal movement.
   Prepare (5, 5);
   Input.Right_Held := True;
   Input.Left_Held := True;

   declare
      Collected : constant Natural :=
        Game_Simulation.Tick (State, World, Player, Input);
   begin
      Check
        (Player.X = 5 and then Collected = 0,
         "Opposing directions cancel during simulation");
   end;

   -- Collision remains active during simulation movement.
   Prepare (2, 2);
   Input.Left_Held := True;

   declare
      Collected : constant Natural :=
        Game_Simulation.Tick (State, World, Player, Input);
   begin
      Check
        (Player.X = 2,
         "Solid wall blocks simulation movement");

      Check
        (Collected = 0,
         "Blocked movement does not collect objects");
   end;

   -- Jump requests reach the physics system and are consumed.
   Prepare (5, 5);
   Input.Jump_Pressed := True;

   declare
      Collected : constant Natural :=
        Game_Simulation.Tick (State, World, Player, Input);
   begin
      Check
        (Player.Y < 5,
         "Jump command moves player upward");

      Check
        (not Input.Jump_Pressed,
         "Simulation consumes jump event");

      Check
        (Collected = 0,
         "Jump through empty space collects nothing");
   end;

   -- Continued simulation returns the player to ground.
   for I in 1 .. 10 loop
      declare
         Collected : constant Natural :=
           Game_Simulation.Tick (State, World, Player, Input);
      begin
         null;
      end;
   end loop;

   Check
     (Player.Y = 5 and then State.Physics.Grounded,
      "Simulation gravity returns player to ground");

   Check
     (State.Tick_Count = 11,
      "Simulation counts multiple fixed updates");

   -- Held movement can coexist with a jump.
   Prepare (5, 5);
   Input.Right_Held := True;
   Input.Jump_Pressed := True;

   declare
      Collected : constant Natural :=
        Game_Simulation.Tick (State, World, Player, Input);
   begin
      Check
        (Player.X = 6 and then Player.Y < 5,
         "Horizontal movement and jumping work together");
   end;

   -- Existing prefab-defined crate behavior is preserved.
   declare
      Crate_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Wooden_Crate);
   begin
      Check
        (Crate_Id /= 0,
         "Simulation level contains a crate");

      if Crate_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Crate_Id);

            Original : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);
         begin
            -- Action plus direction pushes a crate ahead.
            Prepare (Original.X - 1, Original.Y);
            Input.Right_Held := True;
            Input.Action_Held := True;

            declare
               Collected : constant Natural :=
                 Game_Simulation.Tick
                   (State, World, Player, Input);
            begin
               Check
                 (Player.X = Original.X
                  and then Game_World.Get_Entity
                    (World, Id).X = Original.X + 1,
                  "Action and right direction push crate");

               Check
                 (Collected = 0,
                  "Pushing an object collects no item");
            end;

            -- Reset restores the crate before pulling.
            Prepare (Original.X + 1, Original.Y);
            Input.Right_Held := True;
            Input.Action_Held := True;

            declare
               Collected : constant Natural :=
                 Game_Simulation.Tick
                   (State, World, Player, Input);
            begin
               Check
                 (Player.X = Original.X + 2
                  and then Game_World.Get_Entity
                    (World, Id).X = Original.X + 1,
                  "Action and right direction pull crate");

               Check
                 (Collected = 0,
                  "Pulling an object collects no item");
            end;

            -- Without the action button, crates block movement.
            Prepare (Original.X - 1, Original.Y);
            Input.Right_Held := True;

            declare
               Collected : constant Natural :=
                 Game_Simulation.Tick
                   (State, World, Player, Input);
            begin
               Check
                 (Player.X = Original.X - 1
                  and then Game_World.Get_Entity
                    (World, Id).X = Original.X,
                  "Crate blocks ordinary horizontal movement");
            end;
         end;
      end if;
   end;

   -- Verify collectible tracking through the simulation.
   declare
      Key_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Key_Item);
   begin
      Check
        (Key_Id /= 0,
         "Simulation level contains a collectible");

      if Key_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Key_Id);

            Key : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);
         begin
            Prepare (Key.X - 1, Key.Y);
            Input.Right_Held := True;

            declare
               Collected : constant Natural :=
                 Game_Simulation.Tick
                   (State, World, Player, Input);
            begin
               Check
                 (Collected = 1,
                  "Simulation collects an encountered item");

               Check
                 (State.Collected_Total = 1,
                  "Simulation records total collected items");

               Check
                 (not Game_World.Get_Entity
                   (World, Id).Active,
                  "Collected object becomes inactive");
            end;

            -- Another tick must not collect the same item twice.
            Game_Commands.Clear (Input);

            declare
               Collected : constant Natural :=
                 Game_Simulation.Tick
                   (State, World, Player, Input);
            begin
               Check
                 (Collected = 0
                  and then State.Collected_Total = 1,
                  "Collected items cannot be counted twice");
            end;
         end;
      end if;
   end;

   -- Simulation initialization must clear accumulated statistics.
   Player_Logic.Spawn (Player, World);
   Game_Simulation.Initialize (State, World, Player);

   Check
     (State.Tick_Count = 0
      and then State.Collected_Total = 0,
      "Simulation reinitialization clears counters");

   Check
     (State.Physics.Grounded
      and then State.Physics.Vertical_Velocity = 0,
      "Simulation reinitialization restores physics");

   -- Replay the same held walk and jump, including the key on descent.
   declare
      type Sample is record
         X, Y      : Integer;
         Physics   : Player_Physics.Physics_State;
         Collected : Natural;
      end record;
      Trace : array (1 .. 9) of Sample;
      Matches : Boolean := True;
      Cadence : Boolean := True;
   begin
      for Replay in 1 .. 2 loop
         Prepare (5, 5);
         State.Walk_Ticks_Per_Cell := 2;
         Input.Right_Held := True;
         Input.Jump_Pressed := True;
         for T in Trace'Range loop
            Advance;
            Cadence := Cadence and then Player.X = 5 + (T + 1) / 2;
            if Replay = 1 then
               Trace (T) := (Player.X, Player.Y, State.Physics,
                             State.Collected_Total);
            else
               Matches := Matches and then Trace (T) =
                 (Player.X, Player.Y, State.Physics, State.Collected_Total);
            end if;
         end loop;
      end loop;
      Check (Cadence and then Trace (3).Y < 5,
             "Held direction moves immediately and every second tick in air");
      Check (Matches and then State.Physics.Grounded
             and then State.Collected_Total = 1,
             "Replayed jump, movement and key pickup agree on every tick");
   end;

   Input.Right_Held := False;
   Input.Left_Held := True;
   Advance;
   Check (Player.X = 9, "Reversal bypasses the previous repeat wait");
   Input.Right_Held := True;
   Advance;
   Check (Player.X = 9, "Opposing held directions cancel at slow cadence");
   Input.Right_Held := False;
   Advance;
   Check (Player.X = 8, "Movement resumes immediately after cancellation");
   Input.Left_Held := False;
   Advance;
   Input.Left_Held := True;
   Advance;
   Check (Player.X = 7, "Release and repress starts a new step");

   declare
      Crate : constant Game_World.Entity_Id :=
        Game_World.Entity_Id (Find_Entity (Prefab_Registry.Wooden_Crate));
   begin
      Prepare (10, 5);
      State.Walk_Ticks_Per_Cell := 2;
      Input.Right_Held := True;
      Input.Action_Held := True;
      Advance;
      Advance;
      Check (Player.X = 11 and then Game_World.Get_Entity (World, Crate).X = 12,
             "Push moves player and crate only once in two ticks");
      Advance;
      Check (Player.X = 12 and then Game_World.Get_Entity (World, Crate).X = 13,
             "Held push repeats on the next due tick");
      Input.Right_Held := False;
      Input.Left_Held := True;
      Advance;
      Advance;
      Check (Player.X = 11 and then Game_World.Get_Entity (World, Crate).X = 12,
             "Reverse pull moves immediately and then waits");
      Advance;
      Check (Player.X = 10 and then Game_World.Get_Entity (World, Crate).X = 11,
             "Held pull repeats at the walking cadence");
   end;

   -- Reinitialize during a partial jump with a pending repeat wait.
   Prepare (5, 5);
   State.Walk_Ticks_Per_Cell := 2;
   Input.Right_Held := True;
   Input.Jump_Pressed := True;
   Advance;
   Game_World.Reset (World);
   Player_Logic.Spawn (Player, World);
   Game_Simulation.Initialize (State, World, Player);
   Check (State.Physics.Vertical_Offset = 0 and then State.Physics.Grounded
          and then State.Walk_Ticks_Per_Cell = 1,
          "Reset restores aligned physics and default cadence");
   Advance;
   Advance;
   Check (Player.X = 5 and then Player.Y = 5,
          "Held direction after reset moves immediately and on the next tick");

   Level_Data.Load
     ("tests/game/fixtures/jump_obstacles.txt", Level, Success, Error);
   if not Success then
      raise Program_Error with To_String (Error);
   end if;
   Game_World.Initialize (World, Level);
   Prepare (5, 11);
   Input.Right_Held := True;
   Input.Jump_Pressed := True;
   for T in 1 .. 10 loop
      Advance;
   end loop;
   Check (Player.X = 5 and then Player.Y = 11 and then State.Physics.Grounded,
          "Three-tile wall blocks a jump from flat ground");

   Prepare (2, 11);
   Input.Right_Held := True;
   Input.Jump_Pressed := True;
   for T in 1 .. 4 loop
      Advance;
   end loop;
   Check (Player.X = 2 and then Player.Y = 9,
          "Feet must clear the two-tile ledge before the player moves across");
   Advance;
   Check (Player.X = 3 and then Player.Y = 9 and then State.Physics.Grounded,
          "Player can land on the two-tile ledge at the apex");
   Input.Jump_Pressed := True;
   for T in 1 .. 3 loop
      Advance;
   end loop;
   Input.Right_Held := False;
   for T in 1 .. 8 loop
      Advance;
   end loop;
   Check (Player.X = 6 and then Player.Y = 8 and then State.Physics.Grounded,
          "The extra platform makes the three-tile wall reachable");

   Test_Puzzle_Logic (World);
   Test_Environment (World);
   Test_Shadow_Replay (World);

   Level_Data.Load ("tests/game/fixtures/message_regions.txt", Level, Success, Error);
   Check (Success, "Message fixture loads");
   Game_World.Initialize (World, Level);
   Game_Simulation.Restart (State, World, Player);
   Input := (Right_Held => True, others => <>);
   Advance;
   Check (Region_Messages.Opacity (State.Message) = 127, "Halfway through region fade");
   Advance;
   Check (Region_Messages.Opacity (State.Message) = 255, "Same region finishes fade");
   Advance;
   Check (Region_Messages.Caption (State.Message) = "GATE OPEN", "New region replaces caption");
   Advance;
   Check (Region_Messages.Opacity (State.Message) = 170, "Empty region fades previous caption");
   Input := (Restart_Pressed => True, others => <>);
   Advance;
   Check (Region_Messages.Caption (State.Message) = "", "Restart clears region text");

   if Failed then
      raise Program_Error with
        "Game simulation tests failed";
   end if;

   Put_Line ("All game simulation tests passed.");

end Test_Game_Simulation;
