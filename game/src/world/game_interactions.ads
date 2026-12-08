with Game_World;

-- Handles interactions between the player and world objects.
package Game_Interactions is

   -- Collects active items at the specified position.
   -- Items must have the Collect interaction property.
   -- Collected items become inactive and invisible.
   -- Returns the number of items collected.
   function Collect_At
     (World : in out Game_World.World_State;
      X, Y  : Integer) return Natural;

end Game_Interactions;