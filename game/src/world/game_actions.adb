with Game_World;
with Player_Logic;
with Game_Interactions;
with Prefab_Registry;

package body Game_Actions is

   -- Moves the player and handles collectibles along the way.
   function Move_Player
     (World   : in out Game_World.World_State;
      Player  : in out Player_Logic.Player_State;
      Delta_X : Integer) return Natural
   is
      Collected  : Natural := 0;
      Direction  : Integer;
      Remaining  : Integer := Delta_X;
      Previous_X : Integer;
   begin
      -- Collect anything at the player's starting position.
      Collected := Game_Interactions.Collect_At
        (World, Player.X, Player.Y);

      if Delta_X = 0 then
         return Collected;
      end if;

      Direction := (if Delta_X > 0 then 1 else -1);

      -- Process movement one cell at a time.
      while Remaining /= 0 loop
         Previous_X := Player.X;

         -- Use the current world's collision information.
         Player_Logic.Move (Player, Direction, World);

         -- Stop if an obstacle prevented movement.
         exit when Player.X = Previous_X;

         -- Collect any items at the new position.
         Collected := Collected +
           Game_Interactions.Collect_At
             (World, Player.X, Player.Y);

         Remaining := Remaining - Direction;
      end loop;

      return Collected;
   end Move_Player;

   -- Pushes a nearby object one cell in the chosen direction.
   function Push_Object
     (World     : in out Game_World.World_State;
      Player    : in out Player_Logic.Player_State;
      Direction : Integer) return Boolean
   is
      use type Prefab_Registry.Collision_Type;

      Target_X      : Integer;
      Destination_X : Integer;
      Target_Id     : Natural := 0;
   begin
      -- Only one-cell horizontal pushes are supported.
      if Direction /= -1 and then Direction /= 1 then
         return False;
      end if;

      -- The player must be inside a loaded level.
      if Player.X < 1 or else Player.Y < 1
        or else Player.X > Game_World.Width (World)
        or else Player.Y > Game_World.Height (World)
      then
         return False;
      end if;

      Target_X := Player.X + Direction;

      -- The adjacent position must be inside the level.
      if Target_X < 1
        or else Target_X > Game_World.Width (World)
      then
         return False;
      end if;

      -- Find an active, solid, movable and pushable object.
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (I));

            Prefab : constant Prefab_Registry.Prefab_Definition :=
              Prefab_Registry.Get_Prefab (Entity.Kind);
         begin
            if Entity.Active
              and then Entity.X = Target_X
              and then Entity.Y = Player.Y
              and then Prefab.Collision = Prefab_Registry.Solid
            then
               -- Do not push non-pushable solid objects.
               if not Prefab.Movable or else not Prefab.Pushable then
                  return False;
               end if;

               -- Do not push multiple overlapping solid objects.
               if Target_Id /= 0 then
                  return False;
               end if;

               Target_Id := I;
            end if;
         end;
      end loop;

      -- Nothing suitable was found beside the player.
      if Target_Id = 0 then
         return False;
      end if;

      Destination_X := Target_X + Direction;

      -- Reject blocked or out-of-bounds destinations.
      if Game_World.Is_Blocked
        (World, Destination_X, Player.Y)
      then
         return False;
      end if;

      -- All checks passed. Move the object first.
      Game_World.Set_Entity_Position
        (World,
         Game_World.Entity_Id (Target_Id),
         Positive (Destination_X),
         Positive (Player.Y));

      -- The player enters the object's previous position.
      Player.X := Target_X;

      return True;
   end Push_Object;

   -- Moves the player forward while pulling an object from behind.
   function Pull_Object
     (World     : in out Game_World.World_State;
      Player    : in out Player_Logic.Player_State;
      Direction : Integer) return Boolean
   is
      use type Prefab_Registry.Collision_Type;

      Behind_X  : Integer;
      Next_X    : Integer;
      Target_Id : Natural := 0;
   begin
      -- Pulling moves the player exactly one cell left or right.
      if Direction /= -1 and then Direction /= 1 then
         return False;
      end if;

      if Player.X < 1 or else Player.Y < 1
        or else Player.X > Game_World.Width (World)
        or else Player.Y > Game_World.Height (World)
      then
         return False;
      end if;

      Behind_X := Player.X - Direction;
      Next_X := Player.X + Direction;

      -- Both the object and the player's destination must be in bounds.
      if Behind_X < 1 or else Behind_X > Game_World.Width (World)
        or else Next_X < 1 or else Next_X > Game_World.Width (World)
      then
         return False;
      end if;

      -- The player needs free space ahead and at its current location.
      if Game_World.Is_Blocked (World, Next_X, Player.Y)
        or else Game_World.Is_Blocked (World, Player.X, Player.Y)
      then
         return False;
      end if;

      -- Find exactly one active, solid, movable, pullable object behind.
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity
                (World, Game_World.Entity_Id (I));

            Prefab : constant Prefab_Registry.Prefab_Definition :=
              Prefab_Registry.Get_Prefab (Entity.Kind);
         begin
            if Entity.Active
              and then Entity.X = Behind_X
              and then Entity.Y = Player.Y
              and then Prefab.Collision = Prefab_Registry.Solid
            then
               if not Prefab.Movable or else not Prefab.Pullable then
                  return False;
               end if;

               -- Do not pull overlapping solid objects as a group.
               if Target_Id /= 0 then
                  return False;
               end if;

               Target_Id := I;
            end if;
         end;
      end loop;

      if Target_Id = 0 then
         return False;
      end if;

      -- All checks passed: the object follows to the old player cell.
      Game_World.Set_Entity_Position
        (World,
         Game_World.Entity_Id (Target_Id),
         Positive (Player.X),
         Positive (Player.Y));

      Player.X := Next_X;
      return True;
   end Pull_Object;

end Game_Actions;
