with Level_Data;
with Prefab_Registry;
with Game_World;

package body Player_Logic is

   -- Finds the player spawn defined in the current world.
   procedure Spawn
     (Player : out Player_State;
      World  : Game_World.World_State)
   is
      use type Prefab_Registry.Object_Type;

      Spawn_Count : Natural := 0;
      Spawn_X     : Integer := 0;
      Spawn_Y     : Integer := 0;
   begin
      -- Find every player spawn entity.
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

      -- Require exactly one spawn location.
      if Spawn_Count = 0 then
         raise Constraint_Error with
           "Level does not contain a player spawn";
      elsif Spawn_Count > 1 then
         raise Constraint_Error with
           "Level contains multiple player spawns";
      end if;

      Player := (X => Spawn_X, Y => Spawn_Y);
   end Spawn;

   -- Moves the player within the original prototype boundaries.
   procedure Move
     (Player  : in out Player_State;
      Delta_X : Integer)
   is
   begin
      if Player.X + Delta_X > Left_Wall and
         Player.X + Delta_X < Right_Wall
      then
         Player.X := Player.X + Delta_X;
      end if;
   end Move;

   -- Moves the player through the original level map.
   procedure Move
     (Player  : in out Player_State;
      Delta_X : Integer;
      Level   : Level_Data.Level_Map)
   is
      use type Prefab_Registry.Collision_Type;

      Direction : Integer;
      Remaining : Integer := Delta_X;
      Next_X    : Integer;
   begin
      if Level_Data.Width (Level) = 0 or else
         Level_Data.Height (Level) = 0 or else
         Player.X < 1 or else
         Player.Y < 1 or else
         Player.X > Level_Data.Width (Level) or else
         Player.Y > Level_Data.Height (Level)
      then
         return;
      end if;

      if Delta_X = 0 then
         return;
      end if;

      Direction := (if Delta_X > 0 then 1 else -1);

      while Remaining /= 0 loop
         Next_X := Player.X + Direction;

         exit when Next_X < 1 or else
                   Next_X > Level_Data.Width (Level);

         declare
            Kind : constant Prefab_Registry.Object_Type :=
              Level_Data.Prefab_At
                (Level, Positive (Next_X), Positive (Player.Y));

            Prefab : constant Prefab_Registry.Prefab_Definition :=
              Prefab_Registry.Get_Prefab (Kind);
         begin
            exit when Prefab.Collision = Prefab_Registry.Solid;
         end;

         Player.X := Next_X;
         Remaining := Remaining - Direction;
      end loop;
   end Move;

   -- Moves the player using current world collision.
   procedure Move
     (Player  : in out Player_State;
      Delta_X : Integer;
      World   : Game_World.World_State)
   is
      Direction : Integer;
      Remaining : Integer := Delta_X;
      Next_X    : Integer;
   begin
      if Game_World.Width (World) = 0 or else
         Game_World.Height (World) = 0 or else
         Player.X < 1 or else
         Player.Y < 1 or else
         Player.X > Game_World.Width (World) or else
         Player.Y > Game_World.Height (World)
      then
         return;
      end if;

      if Delta_X = 0 then
         return;
      end if;

      Direction := (if Delta_X > 0 then 1 else -1);

      -- Check each cell using the latest world state.
      while Remaining /= 0 loop
         Next_X := Player.X + Direction;

         exit when Game_World.Is_Blocked
           (World, Next_X, Player.Y);

         Player.X := Next_X;
         Remaining := Remaining - Direction;
      end loop;
   end Move;

end Player_Logic;