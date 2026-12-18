with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Prefab_Registry;
with Game_World;

procedure Test_Game_World is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Prefab_Registry.Object_Type;
   use type Game_World.Entity_Id;

   Level   : Level_Data.Level_Map;
   World   : Game_World.World_State;
   Success : Boolean;
   Error   : Unbounded_String;

   Expected_Count : Natural := 0;
   Failed         : Boolean := False;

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
   -- Load the menu level.
   Level_Data.Load
     ("tests/game/fixtures/reference_menu.txt", Level, Success, Error);

   if not Success then
      Put_Line ("FAIL: Unable to load menu: " & To_String (Error));
      raise Program_Error with "Game world test failed";
   end if;

   -- Count the objects in the level.
   for Y in 1 .. Level_Data.Height (Level) loop
      for X in 1 .. Level_Data.Width (Level) loop
         if Level_Data.Prefab_At (Level, X, Y) /=
            Prefab_Registry.Empty
         then
            Expected_Count := Expected_Count + 1;
         end if;
      end loop;
   end loop;

   Game_World.Initialize (World, Level);

   Check
     (Game_World.Width (World) = Level_Data.Width (Level),
      "World width matches the level");

   Check
     (Game_World.Height (World) = Level_Data.Height (Level),
      "World height matches the level");

   Check
     (Game_World.Entity_Count (World) = Expected_Count,
      "Every non-empty map cell creates an entity");

   -- Check the IDs, positions, and types of every entity.
   declare
      Next_Id : Natural := 0;
      Valid   : Boolean := True;
   begin
      for Y in 1 .. Level_Data.Height (Level) loop
         for X in 1 .. Level_Data.Width (Level) loop
            declare
               Kind : constant Prefab_Registry.Object_Type :=
                 Level_Data.Prefab_At (Level, X, Y);
            begin
               if Kind /= Prefab_Registry.Empty then
                  Next_Id := Next_Id + 1;

                  declare
                     Entity : constant Game_World.Entity_State :=
                       Game_World.Get_Entity
                         (World, Game_World.Entity_Id (Next_Id));
                  begin
                     if Entity.Id /= Game_World.Entity_Id (Next_Id)
                       or else Entity.Kind /= Kind
                       or else Entity.X /= X
                       or else Entity.Y /= Y
                       or else not Entity.Active
                       or else not Entity.Visible
                     then
                        Valid := False;
                     end if;
                  end;
               end if;
            end;
         end loop;
      end loop;

      Check (Valid, "Entity IDs, positions, and prefabs match");
   end;

   -- Change two separate objects and check their states.
   if Expected_Count >= 2 then
      declare
         First_Id  : constant Game_World.Entity_Id := 1;
         Second_Id : constant Game_World.Entity_Id := 2;

         Original_First : constant Game_World.Entity_State :=
           Game_World.Get_Entity (World, First_Id);

         Original_Second : constant Game_World.Entity_State :=
           Game_World.Get_Entity (World, Second_Id);
      begin
         Game_World.Set_Entity_Position
           (World, First_Id, 2, 2);

         Check
           (Game_World.Get_Entity (World, First_Id).X = 2
            and then
            Game_World.Get_Entity (World, First_Id).Y = 2,
            "Entity position can be changed");

         Game_World.Set_Entity_Active
           (World, Second_Id, False);

         Check
           (not Game_World.Get_Entity (World, Second_Id).Active,
            "Entity can be deactivated");

         Check
           (Game_World.Get_Entity (World, First_Id).Active
            and then
            Game_World.Get_Entity (World, Second_Id).X =
              Original_Second.X
            and then
            Game_World.Get_Entity (World, Second_Id).Y =
              Original_Second.Y,
            "Changing one entity does not affect another");

         -- Restore the original world.
         Game_World.Reset (World);

         Check
           (Game_World.Get_Entity (World, First_Id).X =
              Original_First.X
            and then
            Game_World.Get_Entity (World, First_Id).Y =
              Original_First.Y,
            "Reset restores original entity position");

         Check
           (Game_World.Get_Entity (World, Second_Id).Active,
            "Reset reactivates deactivated entities");
      end;
   end if;

   Check
     (Game_World.Entity_Count (World) = Expected_Count,
      "Reset preserves the original entity count");

   if Expected_Count > 0 then
      declare
         First_Entity : constant Game_World.Entity_State :=
           Game_World.Get_Entity (World, 1);
      begin
         Check
           (First_Entity.Active and First_Entity.Visible,
            "First entity is active and visible after reset");
      end;
   end if;

   -- Check that invalid IDs are rejected.
   declare
      Rejected : Boolean := False;
   begin
      if Expected_Count < Game_World.Max_Entities then
         begin
            declare
               Invalid_Entity : constant Game_World.Entity_State :=
                 Game_World.Get_Entity
                   (World, Game_World.Entity_Id (Expected_Count + 1));
            begin
               Check (Invalid_Entity.Active, "Unexpected entity");
            end;
         exception
            when Constraint_Error =>
               Rejected := True;
         end;

         Check (Rejected, "Invalid entity IDs are rejected");
      end if;
   end;

   -- Check that positions outside the level are rejected.
   if Expected_Count > 0 then
      declare
         Rejected : Boolean := False;
      begin
         begin
            Game_World.Set_Entity_Position
              (World, 1, Game_World.Width (World) + 1, 1);
         exception
            when Constraint_Error =>
               Rejected := True;
         end;

         Check (Rejected, "Out-of-bounds positions are rejected");
      end;
   end if;

   -- Check collision against the current world.
   Check
     (Game_World.Is_Blocked (World, 1, 1),
      "Wall blocks movement");

   Check
     (not Game_World.Is_Blocked (World, 2, 2),
      "Empty space does not block movement");

   Check
     (Game_World.Is_Blocked (World, 0, 1)
      and then Game_World.Is_Blocked (World, 1, 0)
      and then
        Game_World.Is_Blocked (World, Game_World.Width (World) + 1, 1)
      and then
        Game_World.Is_Blocked (World, 1, Game_World.Height (World) + 1),
      "Positions outside the map are blocked");

   -- Find the crate and key in the loaded level.
   declare
      Crate_Id : Natural := 0;
      Key_Id   : Natural := 0;
      Wall_Id  : Natural := 0;
   begin
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Game_World.Entity_Id (I));
         begin
            if Entity.Kind = Prefab_Registry.Wooden_Crate then
               Crate_Id := I;
            elsif Entity.Kind = Prefab_Registry.Key_Item then
               Key_Id := I;
            elsif Entity.Kind = Prefab_Registry.Brick_Wall
              and then Wall_Id = 0
            then
               Wall_Id := I;
            end if;
         end;
      end loop;

      Check (Crate_Id /= 0, "Test level contains a crate");
      Check (Key_Id /= 0, "Test level contains a collectible");
      Check (Wall_Id /= 0, "Test level contains a wall");

      if Key_Id /= 0 then
         declare
            Key : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (Key_Id));
         begin
            Check
              (not Game_World.Is_Blocked (World, Key.X, Key.Y),
               "Collectible does not block movement");
         end;
      end if;

      if Crate_Id /= 0 then
         declare
            Crate : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (Crate_Id));

            New_X : constant Positive := Crate.X + 1;
         begin
            Check
              (Game_World.Is_Blocked (World, Crate.X, Crate.Y),
               "Crate blocks its original position");

            Check
              (not Game_World.Is_Blocked (World, New_X, Crate.Y),
               "Space next to crate is initially clear");

            -- Move the crate into the adjacent empty cell.
            Game_World.Set_Entity_Position
              (World, Game_World.Entity_Id (Crate_Id),
               New_X, Crate.Y);

            Check
              (not Game_World.Is_Blocked (World, Crate.X, Crate.Y),
               "Moving crate clears its old collision");

            Check
              (Game_World.Is_Blocked (World, New_X, Crate.Y),
               "Moving crate updates its collision");

            Game_World.Set_Entity_Active
              (World, Game_World.Entity_Id (Crate_Id), False);

            Check
              (not Game_World.Is_Blocked (World, New_X, Crate.Y),
               "Inactive crate no longer blocks movement");

            -- Reset restores the crate's original position and state.
            Game_World.Reset (World);

            Check
              (Game_World.Is_Blocked (World, Crate.X, Crate.Y)
               and then
               not Game_World.Is_Blocked (World, New_X, Crate.Y),
               "Reset restores original crate collision");
         end;
      end if;

      if Wall_Id /= 0 then
         declare
            Wall : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (Wall_Id));
         begin
            Game_World.Set_Entity_Active
              (World, Game_World.Entity_Id (Wall_Id), False);

            Check
              (not Game_World.Is_Blocked (World, Wall.X, Wall.Y),
               "Inactive wall no longer blocks movement");

            Game_World.Reset (World);

            Check
              (Game_World.Is_Blocked (World, Wall.X, Wall.Y),
               "Reset restores wall collision");
         end;
      end if;
   end;
   -- Check that visibility is independent of gameplay activity.
   declare
      Wall_Id : Natural := 0;
   begin
      -- Find an existing wall.
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (I));
         begin
            if Entity.Kind = Prefab_Registry.Brick_Wall then
               Wall_Id := I;
               exit;
            end if;
         end;
      end loop;

      Check (Wall_Id /= 0, "Visibility test has a wall");

      if Wall_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Wall_Id);

            Wall : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);
         begin
            -- Hide the wall without deactivating it.
            Game_World.Set_Entity_Visible (World, Id, False);

            Check
              (not Game_World.Get_Entity (World, Id).Visible,
               "Entity can be hidden");

            Check
              (Game_World.Get_Entity (World, Id).Active,
               "Hidden entity remains active");

            Check
              (Game_World.Is_Blocked (World, Wall.X, Wall.Y),
               "Hidden solid entity still blocks movement");

            -- Restore its visibility.
            Game_World.Set_Entity_Visible (World, Id, True);

            Check
              (Game_World.Get_Entity (World, Id).Visible,
               "Entity visibility can be restored");

            -- Verify that resetting also restores visibility.
            Game_World.Set_Entity_Visible (World, Id, False);
            Game_World.Reset (World);

            Check
              (Game_World.Get_Entity (World, Id).Visible,
               "World reset restores entity visibility");
         end;
      end if;
   end;

   if Failed then
      raise Program_Error with "Game world tests failed";
   end if;

   Put_Line ("All game world tests passed.");

end Test_Game_World;