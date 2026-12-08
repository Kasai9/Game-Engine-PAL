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
     ("game/levels/menu.txt", Level, Success, Error);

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
     (Player.Y = 2,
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

   -- The ceiling at row 1 prevents movement through the wall.
   Player_Physics.Step (Physics, Player, World);

   Check
     (Player.Y = 2
      and then Physics.Vertical_Velocity = 0,
      "Ceiling collision stops upward movement");

   -- Gravity eventually returns the player to the floor.
   for I in 1 .. 10 loop
      Player_Physics.Step (Physics, Player, World);
   end loop;

   Check
     (Player.Y = 5 and then Physics.Grounded,
      "Gravity returns player to the floor");

   Check
     (Physics.Vertical_Velocity = 0,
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
     (Player.Y = 4,
      "Gravity moves unsupported player down");

   Player_Physics.Step (Physics, Player, World);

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
   Player_Logic.Spawn (Player, World);
   Player_Physics.Initialize (Physics, Player, World);

   Check
     (Physics.Grounded
      and then Physics.Vertical_Velocity = 0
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

   if Failed then
      raise Program_Error with
        "Player physics tests failed";
   end if;

   Put_Line ("All player physics tests passed.");

end Test_Player_Physics;
