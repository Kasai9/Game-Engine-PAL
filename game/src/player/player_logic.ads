
-- Andres Reyes
-- 02NOV2026

with Level_Data;

-- Defines player position and movement behavior.
package Player_Logic is

   -- Boundaries used by the original movement prototype.
   Left_Wall  : constant Integer := 0;
   Right_Wall : constant Integer := 10;

   -- Stores the player's current position on the game grid.
   type Player_State is record
      X : Integer := 0;
      Y : Integer := 0;
   end record;

   -- Original movement procedure used by the ASCII prototype.
   procedure Move
     (Player  : in out Player_State;
      Delta_X : Integer);

   -- Moves the player horizontally through a loaded level.
   -- Solid objects block movement and map boundaries are enforced.
   -- Item collection and other interactions are handled separately.
   procedure Move
     (Player  : in out Player_State;
      Delta_X : Integer;
      Level   : Level_Data.Level_Map);

end Player_Logic;
