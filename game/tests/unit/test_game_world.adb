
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
     ("game/levels/menu.txt", Level, Success, Error);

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

   if Failed then
      raise Program_Error with "Game world tests failed";
   end if;

   Put_Line ("All game world tests passed.");

end Test_Game_World;
