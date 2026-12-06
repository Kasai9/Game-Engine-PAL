
with Level_Data;
with Prefab_Registry;

package body Player_Logic is

   -- Moves the player within the original prototype boundaries.
   -- Preserved for compatibility with the existing ASCII demo.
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

   -- Moves the player through a loaded level while checking collisions.
   -- Each grid cell represents one movement unit.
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
      -- Reject movement when the level or player position is invalid.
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

      -- Move one cell at a time to prevent skipping obstacles.
      Direction := (if Delta_X > 0 then 1 else -1);

      while Remaining /= 0 loop
         Next_X := Player.X + Direction;

         -- Prevent movement beyond the map boundaries.
         exit when Next_X < 1 or else
                   Next_X > Level_Data.Width (Level);

         declare
            Kind : constant Prefab_Registry.Object_Type :=
              Level_Data.Prefab_At
                (Level, Positive (Next_X), Positive (Player.Y));

            Prefab : constant Prefab_Registry.Prefab_Definition :=
              Prefab_Registry.Get_Prefab (Kind);
         begin
            -- Solid objects block movement.
            -- Triggers, hazards, and empty cells do not block movement.
            exit when Prefab.Collision = Prefab_Registry.Solid;
         end;

         Player.X := Next_X;
         Remaining := Remaining - Direction;
      end loop;
   end Move;

end Player_Logic;
