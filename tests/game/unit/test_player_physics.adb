with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Game_World;
with Player_Logic;
with Player_Physics;

procedure Test_Player_Physics is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;

   Level   : Level_Data.Level_Map;
   World   : Game_World.World_State;
   Player  : Player_Logic.Player_State;
   Physics : Player_Physics.Physics_State;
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

begin
   Level_Data.Load
     ("tests/game/fixtures/reference_menu.txt", Level, Success, Error);

   if not Success then
      raise Program_Error with
        "Unable to load test level: " & To_String (Error);
   end if;

   Game_World.Initialize (World, Level);
   Player_Logic.Spawn (Player, World);
   Player_Physics.Initialize (Physics, Player, World);

   Check
     (Physics.Grounded,
      "Player starts on solid ground");

   Check
     (Physics.Vertical_Velocity = 0,
      "Initial vertical velocity is zero");

   -- A grounded player can start a jump.
   declare
      Started : constant Boolean :=
        Player_Physics.Jump (Physics, Player, World);
   begin
      Check (Started, "Jump starts from ground");
   end;

   Check
     (not Physics.Grounded
      and then Physics.Vertical_Velocity =
        Player_Physics.Jump_Impulse,
      "Jump applies upward velocity");

   -- The first tick moves the player upward.
   Player_Physics.Step (Physics, Player, World);

   Check
     (Player.Y = 4 and then Physics.Vertical_Offset > 0,
      "Player moves upward during jump");

   -- A second jump while airborne must be rejected.
   declare
      Before : constant Integer := Physics.Vertical_Velocity;
      Started : constant Boolean :=
        Player_Physics.Jump (Physics, Player, World);
   begin
      Check
        (not Started
         and then Physics.Vertical_Velocity = Before,
         "Double jump is rejected");
   end;

   -- Measure from the grounded start, including the tick already taken.
   declare
      Tile      : constant Positive := Player_Physics.Subcells_Per_Tile;
      Ticks     : Positive := 1;
      Peak_Rise : Integer := (5 - Player.Y) * Tile - Physics.Vertical_Offset;
      Apex_Row  : Integer := Player.Y;
      Last_Row  : Integer;
      Gradual   : Boolean := True;
      procedure Trace is
      begin
         Put_Line ("Jump tick" & Ticks'Image & " row" & Player.Y'Image & " offset"
                   & Physics.Vertical_Offset'Image & " velocity" & Physics.Vertical_Velocity'Image
                   & " grounded " & Physics.Grounded'Image);
      end Trace;
   begin
      Trace;
      while not Physics.Grounded and then Ticks < 16 loop
         Last_Row := Player.Y;
         Player_Physics.Step (Physics, Player, World);
         Ticks := Ticks + 1;
         Trace;
         Gradual := Gradual and then abs (Player.Y - Last_Row) <= 1;
         Apex_Row := Integer'Min (Apex_Row, Player.Y);
         Peak_Rise := Integer'Max
           (Peak_Rise, (5 - Player.Y) * Tile - Physics.Vertical_Offset);
      end loop;
      Put_Line ("Measured jump:" & Peak_Rise'Image & " subcells in"
                & Ticks'Image & " ticks (takeoff to landing)");
      Check (Gradual and then Apex_Row = 3 and then Peak_Rise = 2 * Tile,
             "Jump rises progressively by two tiles");
      Check (Physics.Grounded and then Ticks in 9 .. 10,
             "Ground-to-ground duration is 0.7 to 0.9 seconds at 12 Hz");
   end;

   Check
     (Player.Y = 5 and then Physics.Grounded,
      "Gravity returns player to the floor");

   Check
     (Physics.Vertical_Velocity = 0 and then Physics.Vertical_Offset = 0,
      "Landing stops downward velocity");

   -- Repeated ticks must not move a grounded player.
   for I in 1 .. 5 loop
      Player_Physics.Step (Physics, Player, World);
   end loop;

   Check
     (Player.Y = 5,
      "Ground prevents falling through the floor");

   -- Falling from an unsupported position.
   Player := (X => 5, Y => 3);
   Player_Physics.Initialize (Physics, Player, World);

   Check
     (not Physics.Grounded,
      "Unsupported player starts airborne");

   declare
      Started : constant Boolean :=
        Player_Physics.Jump (Physics, Player, World);
   begin
      Check
        (not Started,
         "Player cannot jump without ground support");
   end;

   Player_Physics.Step (Physics, Player, World);

   Check
     (Player.Y = 3 and then Physics.Vertical_Offset > 0,
      "Gravity moves unsupported player down");

   Check (not Player_Physics.Jump (Physics, Player, World),
          "Player cannot jump while falling");

   for I in 1 .. 5 loop
      Player_Physics.Step (Physics, Player, World);
   end loop;

   Check
     (Player.Y = 5 and then Physics.Grounded,
      "Falling player lands on ground");

   -- A crate should work as a solid supporting platform.
   Player := (X => 11, Y => 4);
   Player_Physics.Initialize (Physics, Player, World);

   Check
     (Physics.Grounded,
      "Solid crate provides ground support");

   declare
      Started : constant Boolean :=
        Player_Physics.Jump (Physics, Player, World);
   begin
      Check
        (Started,
         "Player can jump from a solid crate");
   end;

   -- Resetting physics clears any ongoing jump.
   Player_Physics.Step (Physics, Player, World);
   Player_Logic.Spawn (Player, World);
   Player_Physics.Initialize (Physics, Player, World);

   Check
     (Physics.Grounded
      and then Physics.Vertical_Velocity = 0
      and then Physics.Vertical_Offset = 0
      and then Player.Y = 5,
      "Respawn restores initial physics state");

   -- Invalid positions must not cause uncontrolled movement.
   Player := (X => 0, Y => 0);
   Player_Physics.Initialize (Physics, Player, World);
   Player_Physics.Step (Physics, Player, World);

   Check
     (not Physics.Grounded
      and then Physics.Vertical_Velocity = 0
      and then Player.Y = 0,
      "Invalid player position is handled safely");

   Level_Data.Load
     ("tests/game/fixtures/jump_obstacles.txt", Level, Success, Error);
   if not Success then
      raise Program_Error with To_String (Error);
   end if;
   Game_World.Initialize (World, Level);

   Player := (X => 7, Y => 11);
   Player_Physics.Initialize (Physics, Player, World);
   Check (Player_Physics.Jump (Physics, Player, World),
          "Jump starts below low ceiling");
   Player_Physics.Step (Physics, Player, World);
   Player_Physics.Step (Physics, Player, World);
   Check (Player.Y = 10 and then Physics.Vertical_Offset = 0
          and then Physics.Vertical_Velocity = 0 and then not Physics.Grounded,
          "Ceiling stops ascent at its lower face");
   Check (not Player_Physics.Jump (Physics, Player, World),
          "Ceiling contact does not grant a second jump");

   Player := (X => 8, Y => 1);
   Player_Physics.Initialize (Physics, Player, World);
   declare
      Fastest : Integer := 0;
   begin
      for I in 1 .. 16 loop
         Player_Physics.Step (Physics, Player, World);
         Fastest := Integer'Max (Fastest, Physics.Vertical_Velocity);
         exit when Physics.Grounded;
      end loop;
      Check (Fastest = Player_Physics.Maximum_Fall_Speed,
             "Long fall reaches the configured speed cap");
      Check (Physics.Grounded and then Player.Y = 9
             and then Physics.Vertical_Velocity = 0
             and then Physics.Vertical_Offset = 0,
             "Fast fall lands on the one-row crate above empty space");
   end;

   if Failed then
      raise Program_Error with
        "Player physics tests failed";
   end if;

   Put_Line ("All player physics tests passed.");

end Test_Player_Physics;
