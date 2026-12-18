with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Player_Logic;
with Level_Data;
with Game_World;
with Prefab_Registry;

procedure Test_Player_Logic is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Prefab_Registry.Object_Type;

   Hero    : Player_Logic.Player_State;
   Level   : Level_Data.Level_Map;
   World   : Game_World.World_State;
   Success : Boolean;
   Error   : Unbounded_String;
   Failed  : Boolean := False;

   procedure Check (Condition : Boolean; Message : String) is
   begin
      if Condition then
         Put_Line ("PASS: " & Message);
      else
         Put_Line ("FAIL: " & Message);
         Failed := True;
      end if;
   end Check;

begin
   -- Original prototype movement tests.
   Hero.X := 9;
   Player_Logic.Move (Hero, 1);
   Check (Hero.X = 9, "Right wall stops movement");

   Hero.X := 1;
   Player_Logic.Move (Hero, -1);
   Check (Hero.X = 1, "Left wall stops movement");

   Hero.X := 5;
   Player_Logic.Move (Hero, 1);
   Check (Hero.X = 6, "Normal movement works");

   -- Load the level and initialize the world.
   Level_Data.Load
     ("tests/game/fixtures/reference_menu.txt", Level, Success, Error);

   if not Success then
      Put_Line ("FAIL: " & To_String (Error));
      raise Program_Error with "Unable to load test level";
   end if;

   Game_World.Initialize (World, Level);

   -- Find the expected spawn location from the level itself.
   declare
      Spawn_Count : Natural := 0;
      Spawn_X     : Integer := 0;
      Spawn_Y     : Integer := 0;
   begin
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (I));
         begin
            if Entity.Kind = Prefab_Registry.Player_Spawn then
               Spawn_Count := Spawn_Count + 1;
               Spawn_X := Entity.X;
               Spawn_Y := Entity.Y;
            end if;
         end;
      end loop;

      Check
        (Spawn_Count = 1,
         "Level contains exactly one player spawn");

      if Spawn_Count = 1 then

         -- Spawn automatically using the loaded level.
         Player_Logic.Spawn (Hero, World);

         Check
           (Hero.X = Spawn_X and then Hero.Y = Spawn_Y,
            "Player spawns at the level-defined location");

         -- Move away from the spawn and restore the player.
         Hero.X := Spawn_X + 2;

         Player_Logic.Spawn (Hero, World);

         Check
           (Hero.X = Spawn_X and then Hero.Y = Spawn_Y,
            "Spawning again restores the original position");

         -- Reset both the world and the player.
         Hero.X := Spawn_X + 2;
         Game_World.Reset (World);
         Player_Logic.Spawn (Hero, World);

         Check
           (Hero.X = Spawn_X and then Hero.Y = Spawn_Y,
            "Player returns to spawn after level reset");
      end if;
   end;

   -- Check movement against a permanent wall.
   Hero := (X => 2, Y => 2);
   Player_Logic.Move (Hero, -5, World);

   Check
     (Hero.X = 2,
      "Player cannot move through a wall");

   -- Check movement through empty cells.
   Hero := (X => 2, Y => 2);
   Player_Logic.Move (Hero, 3, World);

   Check
     (Hero.X = 5,
      "Player moves through empty space");

   -- Check movement against the map boundary.
   Hero := (X => 2, Y => 2);
   Player_Logic.Move (Hero, -100, World);

   Check
     (Hero.X = 2,
      "Player cannot leave the map");

   -- Find the crate and test movement against its current position.
   declare
      Crate_Id : Natural := 0;
   begin
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (I));
         begin
            if Entity.Kind = Prefab_Registry.Wooden_Crate then
               Crate_Id := I;
               exit;
            end if;
         end;
      end loop;

      Check (Crate_Id /= 0, "Test level contains a crate");

      if Crate_Id /= 0 then
         declare
            Crate : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (Crate_Id));

            Old_X : constant Positive := Crate.X;
            New_X : constant Positive := Crate.X + 1;
            Y     : constant Positive := Crate.Y;
         begin
            Check
              (Old_X > 2
               and then New_X < Game_World.Width (World)
               and then not Game_World.Is_Blocked (World, New_X, Y),
               "Crate has space to move right");

            if Old_X > 2
              and then New_X < Game_World.Width (World)
              and then not Game_World.Is_Blocked (World, New_X, Y)
            then

               Hero := (X => Old_X - 2, Y => Y);
               Player_Logic.Move (Hero, 3, World);

               Check
                 (Hero.X = Old_X - 1,
                  "Player stops at the original crate position");

               -- Move the crate one cell to the right.
               Game_World.Set_Entity_Position
                 (World, Game_World.Entity_Id (Crate_Id),
                  New_X, Y);

               Player_Logic.Move (Hero, 1, World);

               Check
                 (Hero.X = Old_X,
                  "Player can enter the crate's old position");

               Player_Logic.Move (Hero, 1, World);

               Check
                 (Hero.X = Old_X,
                  "Player stops at the crate's new position");

               -- Inactive crates should no longer block movement.
               Game_World.Set_Entity_Active
                 (World, Game_World.Entity_Id (Crate_Id), False);

               Player_Logic.Move (Hero, 1, World);

               Check
                 (Hero.X = New_X,
                  "Player can pass through an inactive crate");

               -- Reset the crate and verify collision is restored.
               Game_World.Reset (World);

               Hero := (X => Old_X - 1, Y => Y);
               Player_Logic.Move (Hero, 2, World);

               Check
                 (Hero.X = Old_X - 1,
                  "Reset restores the original crate collision");
            end if;
         end;
      end if;
   end;

   if Failed then
      raise Program_Error with "Player movement tests failed";
   end if;

   Put_Line ("All player movement tests passed.");

end Test_Player_Logic;