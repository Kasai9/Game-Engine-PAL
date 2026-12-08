with Level_Data;
with Game_World;

package Player_Logic is

   Left_Wall  : constant Integer := 0;
   Right_Wall : constant Integer := 10;

   type Player_State is record
      X : Integer := 0;
      Y : Integer := 0;
   end record;

   -- Places the player at the spawn defined by the loaded world.
   -- Can also be called after a level reset.
   procedure Spawn
     (Player : out Player_State;
      World  : Game_World.World_State);

   -- Original prototype movement.
   procedure Move
     (Player  : in out Player_State;
      Delta_X : Integer);

   -- Movement using the original level map.
   procedure Move
     (Player  : in out Player_State;
      Delta_X : Integer;
      Level   : Level_Data.Level_Map);

   -- Movement using current world collisions.
   procedure Move
     (Player  : in out Player_State;
      Delta_X : Integer;
      World   : Game_World.World_State);

end Player_Logic;