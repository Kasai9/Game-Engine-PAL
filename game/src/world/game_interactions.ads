with Game_World;
with Player_Logic;

-- Handles interactions between the player and world objects.
package Game_Interactions is

   -- Samples one occupied footprint. False requests an immediate respawn.
   function Apply_Contact
     (World : in out Game_World.World_State; X, Top, Bottom : Integer;
      Collected : in out Natural) return Boolean;

   procedure Respawn
     (World : in out Game_World.World_State; Player : out Player_Logic.Player_State);

   -- Collects active items at the specified position.
   -- Items must have the Collect interaction property.
   -- Collected items become inactive and invisible.
   -- Returns the number of items collected.
   function Collect_At
     (World : in out Game_World.World_State;
      X, Y  : Integer) return Natural;

end Game_Interactions;
