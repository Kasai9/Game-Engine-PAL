with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Game_World;
with Player_Logic;
with Player_Physics;
with Game_Commands;
with Game_Simulation;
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

begin
   Level_Data.Load
     ("game/levels/menu.txt", Level, Success, Error);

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

   if Failed then
      raise Program_Error with
        "Game simulation tests failed";
   end if;

   Put_Line ("All game simulation tests passed.");

end Test_Game_Simulation;
