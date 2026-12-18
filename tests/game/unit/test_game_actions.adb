with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Game_World;
with Player_Logic;
with Game_Actions;
with Prefab_Registry;

procedure Test_Game_Actions is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Prefab_Registry.Object_Type;

   Level   : Level_Data.Level_Map;
   World   : Game_World.World_State;
   Player  : Player_Logic.Player_State;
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

   -- Finds an entity of the requested type.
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

   -- Finds a wall at a specific map position.
   function Find_Wall_At
     (X, Y : Positive) return Natural
   is
   begin
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (I));
         begin
            if Entity.Kind = Prefab_Registry.Brick_Wall
              and then Entity.X = X
              and then Entity.Y = Y
            then
               return I;
            end if;
         end;
      end loop;

      return 0;
   end Find_Wall_At;

begin
   Level_Data.Load
     ("tests/game/fixtures/reference_menu.txt", Level, Success, Error);

   if not Success then
      raise Program_Error with
        "Unable to load test level: " & To_String (Error);
   end if;

   Game_World.Initialize (World, Level);
   Player_Logic.Spawn (Player, World);

   -- Verify movement and collectible behavior.
   declare
      Key_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Key_Item);
   begin
      Check (Key_Id /= 0, "Test level has a collectible");

      if Key_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Key_Id);

            Key : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);

            Collected : Natural;
         begin
            Player := (X => Key.X - 1, Y => Key.Y);

            Collected := Game_Actions.Move_Player
              (World, Player, 1);

            Check
              (Player.X = Key.X,
               "Player moves onto collectible");

            Check
              (Collected = 1,
               "Moving onto collectible collects it");

            Check
              (not Game_World.Get_Entity (World, Id).Active,
               "Collected object becomes inactive");

            Check
              (not Game_World.Get_Entity (World, Id).Visible,
               "Collected object becomes invisible");

            Collected := Game_Actions.Move_Player
              (World, Player, 0);

            Check
              (Collected = 0,
               "Collected item cannot be collected again");

            Game_World.Reset (World);

            Player := (X => Key.X - 2, Y => Key.Y);

            Collected := Game_Actions.Move_Player
              (World, Player, 4);

            Check
              (Collected = 1,
               "Multi-cell movement collects items along the path");

            Check
              (Player.X = Key.X + 2,
               "Multi-cell movement reaches the correct position");

            Game_World.Reset (World);

            Player := (X => Key.X, Y => Key.Y);

            Collected := Game_Actions.Move_Player
              (World, Player, 0);

            Check
              (Collected = 1,
               "Collectible at starting position is collected");

            Game_World.Reset (World);

            Player := (X => Key.X - 1, Y => Key.Y);

            Collected := Game_Actions.Move_Player
              (World, Player, -1);

            Check
              (Collected = 0,
               "Moving away does not collect the item");

            Check
              (Game_World.Get_Entity (World, Id).Active,
               "Uncollected item remains active");
         end;
      end if;
   end;

   -- Verify walls stop movement.
   Game_World.Reset (World);
   Player := (X => 2, Y => 2);

   declare
      Collected : constant Natural :=
        Game_Actions.Move_Player (World, Player, -5);
   begin
      Check
        (Player.X = 2,
         "Player stops before a solid wall");

      Check
        (Collected = 0,
         "Blocked movement does not collect items");
   end;

   -- Verify pushing using the current crate prefab.
   declare
      Crate_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Wooden_Crate);
   begin
      Check (Crate_Id /= 0, "Test level has a pushable object");

      if Crate_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Crate_Id);

            Original : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);

            Result : Boolean;
         begin
            -- Push to the right.
            Game_World.Reset (World);
            Player :=
              (X => Original.X - 1, Y => Original.Y);

            Result := Game_Actions.Push_Object
              (World, Player, 1);

            Check (Result, "Push right succeeds");

            Check
              (Player.X = Original.X
               and then
               Game_World.Get_Entity (World, Id).X =
                 Original.X + 1,
               "Right push updates both positions");

            -- Push to the left.
            Game_World.Reset (World);
            Player :=
              (X => Original.X + 1, Y => Original.Y);

            Result := Game_Actions.Push_Object
              (World, Player, -1);

            Check (Result, "Push left succeeds");

            Check
              (Player.X = Original.X
               and then
               Game_World.Get_Entity (World, Id).X =
                 Original.X - 1,
               "Left push updates both positions");

            -- Invalid directions must not move anything.
            Game_World.Reset (World);
            Player :=
              (X => Original.X - 1, Y => Original.Y);

            Result := Game_Actions.Push_Object
              (World, Player, 0);

            Check
              (not Result
               and then Player.X = Original.X - 1
               and then
               Game_World.Get_Entity (World, Id).X = Original.X,
               "Zero direction is rejected");

            Result := Game_Actions.Push_Object
              (World, Player, 2);

            Check
              (not Result
               and then Player.X = Original.X - 1
               and then
               Game_World.Get_Entity (World, Id).X = Original.X,
               "Direction 2 is rejected");

            Result := Game_Actions.Push_Object
              (World, Player, -2);

            Check
              (not Result
               and then Player.X = Original.X - 1
               and then
               Game_World.Get_Entity (World, Id).X = Original.X,
               "Direction -2 is rejected");

            -- An inactive object cannot be pushed.
            Game_World.Reset (World);
            Game_World.Set_Entity_Active
              (World, Id, False);

            Player :=
              (X => Original.X - 1, Y => Original.Y);

            Result := Game_Actions.Push_Object
              (World, Player, 1);

            Check
              (not Result
               and then Player.X = Original.X - 1
               and then
               Game_World.Get_Entity (World, Id).X = Original.X,
               "Inactive object cannot be pushed");

            -- A solid object at the destination prevents pushing.
            Game_World.Reset (World);

            declare
               Wall_Id : constant Natural :=
                 Find_Wall_At (1, 2);
            begin
               Check
                 (Wall_Id /= 0,
                  "Blocked destination test has a wall");

               if Wall_Id /= 0 then
                  Game_World.Set_Entity_Position
                    (World,
                     Game_World.Entity_Id (Wall_Id),
                     Original.X + 1,
                     Original.Y);

                  Player :=
                    (X => Original.X - 1, Y => Original.Y);

                  Result := Game_Actions.Push_Object
                    (World, Player, 1);

                  Check
                    (not Result
                     and then Player.X = Original.X - 1
                     and then
                     Game_World.Get_Entity (World, Id).X =
                       Original.X,
                     "Blocked destination rejects push");
               end if;
            end;

            -- Moving beyond the map boundary is rejected.
            Game_World.Reset (World);

            declare
               Wall_Id : constant Natural :=
                 Find_Wall_At (1, 3);
            begin
               Check
                 (Wall_Id /= 0,
                  "Boundary test has a wall");

               if Wall_Id /= 0 then
                  Game_World.Set_Entity_Active
                    (World, Game_World.Entity_Id (Wall_Id),
                     False);

                  Game_World.Set_Entity_Position
                    (World, Id, 1, 3);

                  Player := (X => 2, Y => 3);

                  Result := Game_Actions.Push_Object
                    (World, Player, -1);

                  Check
                    (not Result
                     and then Player.X = 2
                     and then
                     Game_World.Get_Entity (World, Id).X = 1,
                     "Out-of-bounds push is rejected");
               end if;
            end;

            -- Reset restores the crate's original position.
            Game_World.Reset (World);

            Player :=
              (X => Original.X - 1, Y => Original.Y);

            Result := Game_Actions.Push_Object
              (World, Player, 1);

            Game_World.Reset (World);

            Check
              (Result
               and then
               Game_World.Get_Entity (World, Id).X = Original.X
               and then
               Game_World.Get_Entity (World, Id).Y = Original.Y
               and then
               Game_World.Get_Entity (World, Id).Active,
               "World reset restores pushed object");
         end;
      end if;
   end;

   -- A wall is solid but not pushable.
   Game_World.Reset (World);

   declare
      Wall_Id : constant Natural :=
        Find_Wall_At (1, 2);
   begin
      Check
        (Wall_Id /= 0,
         "Non-pushable test has a wall");

      if Wall_Id /= 0 then
         Player := (X => 2, Y => 2);

         declare
            Result : constant Boolean :=
              Game_Actions.Push_Object (World, Player, -1);
         begin
            Check
              (not Result
               and then Player.X = 2
               and then
               Game_World.Get_Entity
                 (World, Game_World.Entity_Id (Wall_Id)).X = 1,
               "Non-pushable wall cannot be moved");
         end;
      end if;
   end;

   -- Verify pulling using the same prefab-driven object properties.
   declare
      Crate_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Wooden_Crate);
   begin
      Check (Crate_Id /= 0, "Pull test has a movable object");

      if Crate_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Crate_Id);

            Original : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);

            Result : Boolean;
         begin
            -- A player to the right pulls the object to the right.
            Game_World.Reset (World);
            Player := (X => Original.X + 1, Y => Original.Y);
            Result := Game_Actions.Pull_Object (World, Player, 1);

            Check (Result, "Pull right succeeds");
            Check
              (Player.X = Original.X + 2
               and then Game_World.Get_Entity (World, Id).X =
                 Original.X + 1,
               "Right pull moves player and object one cell");

            -- A player to the left pulls the object to the left.
            Game_World.Reset (World);
            Player := (X => Original.X - 1, Y => Original.Y);
            Result := Game_Actions.Pull_Object (World, Player, -1);

            Check (Result, "Pull left succeeds");
            Check
              (Player.X = Original.X - 2
               and then Game_World.Get_Entity (World, Id).X =
                 Original.X - 1,
               "Left pull moves player and object one cell");

            -- Invalid directions cannot change either position.
            Game_World.Reset (World);
            Player := (X => Original.X + 1, Y => Original.Y);

            for Direction in -2 .. 2 loop
               if Direction /= -1 and then Direction /= 1 then
                  Result := Game_Actions.Pull_Object
                    (World, Player, Direction);
                  Check
                    (not Result
                     and then Player.X = Original.X + 1
                     and then Game_World.Get_Entity (World, Id).X =
                       Original.X,
                     "Invalid pull direction" & Integer'Image (Direction));
               end if;
            end loop;

            -- The object must be active.
            Game_World.Reset (World);
            Game_World.Set_Entity_Active (World, Id, False);
            Player := (X => Original.X + 1, Y => Original.Y);
            Result := Game_Actions.Pull_Object (World, Player, 1);
            Check
              (not Result
               and then Player.X = Original.X + 1
               and then Game_World.Get_Entity (World, Id).X = Original.X,
               "Inactive object cannot be pulled");

            -- The player cannot move into an occupied destination.
            Game_World.Reset (World);
            declare
               Wall_Id : constant Natural := Find_Wall_At (1, 2);
            begin
               Check (Wall_Id /= 0, "Blocked pull test has a wall");
               if Wall_Id /= 0 then
                  Game_World.Set_Entity_Position
                    (World, Game_World.Entity_Id (Wall_Id),
                     Original.X + 2, Original.Y);
                  Player := (X => Original.X + 1, Y => Original.Y);
                  Result := Game_Actions.Pull_Object (World, Player, 1);
                  Check
                    (not Result
                     and then Player.X = Original.X + 1
                     and then Game_World.Get_Entity (World, Id).X =
                       Original.X,
                     "Blocked player destination rejects pull");
               end if;
            end;

            -- An additional solid object overlapping the crate blocks it.
            Game_World.Reset (World);
            declare
               Wall_Id : constant Natural := Find_Wall_At (1, 2);
            begin
               if Wall_Id /= 0 then
                  Game_World.Set_Entity_Position
                    (World, Game_World.Entity_Id (Wall_Id),
                     Original.X, Original.Y);
                  Player := (X => Original.X + 1, Y => Original.Y);
                  Result := Game_Actions.Pull_Object (World, Player, 1);
                  Check
                    (not Result
                     and then Player.X = Original.X + 1
                     and then Game_World.Get_Entity (World, Id).X =
                       Original.X,
                     "Overlapping solid objects cannot be pulled");
               end if;
            end;

            -- The player cannot pull beyond the edge of the level.
            Game_World.Reset (World);
            declare
               Wall_Id : constant Natural := Find_Wall_At (1, 3);
            begin
               Check (Wall_Id /= 0, "Pull boundary test has a wall");
               if Wall_Id /= 0 then
                  Game_World.Set_Entity_Active
                    (World, Game_World.Entity_Id (Wall_Id), False);
                  Game_World.Set_Entity_Position (World, Id, 2, 3);
                  Player := (X => 1, Y => 3);
                  Result := Game_Actions.Pull_Object (World, Player, -1);
                  Check
                    (not Result
                     and then Player.X = 1
                     and then Game_World.Get_Entity (World, Id).X = 2,
                     "Out-of-bounds pull is rejected");
               end if;
            end;

            -- Reset restores object position after a valid pull.
            Game_World.Reset (World);
            Player := (X => Original.X + 1, Y => Original.Y);
            Result := Game_Actions.Pull_Object (World, Player, 1);
            Game_World.Reset (World);
            Check
              (Result
               and then Game_World.Get_Entity (World, Id).X = Original.X
               and then Game_World.Get_Entity (World, Id).Y = Original.Y
               and then Game_World.Get_Entity (World, Id).Active,
               "Reset restores pulled object");
         end;
      end if;
   end;

   -- A solid wall lacks the pullable property.
   Game_World.Reset (World);
   declare
      Wall_Id : constant Natural := Find_Wall_At (1, 2);
   begin
      Check (Wall_Id /= 0, "Non-pullable test has a wall");
      if Wall_Id /= 0 then
         Player := (X => 2, Y => 2);
         declare
            Result : constant Boolean :=
              Game_Actions.Pull_Object (World, Player, 1);
         begin
            Check
              (not Result
               and then Player.X = 2
               and then Game_World.Get_Entity
                 (World, Game_World.Entity_Id (Wall_Id)).X = 1,
               "Non-pullable wall cannot move");
         end;
      end if;
   end;

   -- No adjacent solid object means there is nothing to pull.
   Game_World.Reset (World);
   Player := (X => 5, Y => 3);
   declare
      Result : constant Boolean :=
        Game_Actions.Pull_Object (World, Player, 1);
   begin
      Check (not Result and then Player.X = 5,
             "Pull without adjacent object is rejected");
   end;

   if Failed then
      raise Program_Error with "Game action tests failed";
   end if;

   Put_Line ("All game action tests passed.");

end Test_Game_Actions;
