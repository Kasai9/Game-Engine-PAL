with Game_World;
with Player_Logic;

-- Coordinates player actions with the current game world.
package Game_Actions is

   -- Grid-only movement visits each crossed cell. Switches and pickups
   -- apply in order. Spikes restore the world/player and end the move.
   -- Returns the number of collectibles picked up.
   function Move_Player
     (World   : in out Game_World.World_State;
      Player  : in out Player_Logic.Player_State;
      Delta_X : Integer) return Natural;

   -- Pushes an adjacent object one cell horizontally.
   -- Direction must be -1 (left) or 1 (right).
   -- The object must be movable and pushable.
   -- On success, the object moves first, then the player
   -- enters the object's previous position.
   -- Returns True if the push succeeds.
   function Push_Object
     (World     : in out Game_World.World_State;
      Player    : in out Player_Logic.Player_State;
      Direction : Integer) return Boolean;

   -- Pulls the adjacent object behind the player one cell.
   -- Direction is the direction the player moves (-1 or 1).
   -- The object must be movable and pullable.
   -- On success, the player moves forward and the object
   -- follows into the player's previous position.
   function Pull_Object
     (World     : in out Game_World.World_State;
      Player    : in out Player_Logic.Player_State;
      Direction : Integer) return Boolean;

end Game_Actions;
