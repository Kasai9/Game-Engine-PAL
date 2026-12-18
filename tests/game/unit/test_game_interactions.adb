with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Game_World;
with Game_Interactions;
with Prefab_Registry;

procedure Test_Game_Interactions is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Prefab_Registry.Object_Type;

   Level   : Level_Data.Level_Map;
   World   : Game_World.World_State;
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
   -- Load the test level and create the world.
   Level_Data.Load
     ("tests/game/fixtures/reference_menu.txt", Level, Success, Error);

   if not Success then
      raise Program_Error with
        "Unable to load level: " & To_String (Error);
   end if;

   Game_World.Initialize (World, Level);

   -- Find a collectible defined by the level.
   declare
      Key_Id : Natural := 0;
   begin
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (I));
         begin
            if Entity.Kind = Prefab_Registry.Key_Item then
               Key_Id := I;
               exit;
            end if;
         end;
      end loop;

      Check (Key_Id /= 0, "Test level contains a collectible");

      if Key_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Key_Id);

            Item : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);

            Count : Natural;
         begin
            -- Collecting an item from another position does nothing.
            Count := Game_Interactions.Collect_At
              (World, 2, 2);

            Check
              (Count = 0,
               "Empty space contains no collectibles");

            -- Collect the item at its current position.
            Count := Game_Interactions.Collect_At
              (World, Item.X, Item.Y);

            Check
              (Count = 1,
               "Collectible is detected at its position");

            Check
              (not Game_World.Get_Entity (World, Id).Active,
               "Collected item becomes inactive");

            Check
              (not Game_World.Get_Entity (World, Id).Visible,
               "Collected item becomes invisible");

            -- An inactive item cannot be collected again.
            Count := Game_Interactions.Collect_At
              (World, Item.X, Item.Y);

            Check
              (Count = 0,
               "Collectible cannot be collected twice");

            -- Reset restores the original item.
            Game_World.Reset (World);

            Check
              (Game_World.Get_Entity (World, Id).Active,
               "Reset reactivates the collectible");

            Check
              (Game_World.Get_Entity (World, Id).Visible,
               "Reset restores collectible visibility");

            -- The restored collectible can be collected again.
            Count := Game_Interactions.Collect_At
              (World, Item.X, Item.Y);

            Check
              (Count = 1,
               "Collectible works again after reset");

            Game_World.Reset (World);

            -- Move the collectible and test its new position.
            Game_World.Set_Entity_Position
              (World, Id, 5, 3);

            Count := Game_Interactions.Collect_At
              (World, Item.X, Item.Y);

            Check
              (Count = 0,
               "Original item position is no longer collectible");

            Count := Game_Interactions.Collect_At
              (World, 5, 3);

            Check
              (Count = 1,
               "Collectible follows its current position");
         end;
      end if;
   end;

   -- Check positions outside the map.
   Check
     (Game_Interactions.Collect_At (World, 0, 0) = 0,
      "Out-of-bounds positions contain no collectibles");

   Check
     (Game_Interactions.Collect_At
        (World, Game_World.Width (World) + 1, 1) = 0,
      "Positions beyond the map contain no collectibles");

   -- Non-collectible objects must remain unchanged.
   Game_World.Reset (World);

   declare
      Wall_Id : Natural := 0;
   begin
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

      Check (Wall_Id /= 0, "Test level contains a wall");

      if Wall_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Wall_Id);

            Wall : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);

            Count : Natural;
         begin
            Count := Game_Interactions.Collect_At
              (World, Wall.X, Wall.Y);

            Check
              (Count = 0,
               "Walls cannot be collected");

            Check
              (Game_World.Get_Entity (World, Id).Active
               and then Game_World.Get_Entity (World, Id).Visible,
               "Non-collectible objects remain unchanged");
         end;
      end if;
   end;

   if Failed then
      raise Program_Error with
        "Game interaction tests failed";
   end if;

   Put_Line ("All game interaction tests passed.");

end Test_Game_Interactions;