with Player_Logic;
with Game_World;

-- Handles vertical motion independently of rendering.
package Player_Physics is

   -- Grid cells per simulation tick.
   Gravity_Acceleration : constant Integer := 1;
   Maximum_Fall_Speed   : constant Integer := 3;
   Jump_Impulse         : constant Integer := -4;

   -- Positive Y points downward in the level map.
   type Physics_State is record
      Vertical_Velocity : Integer := 0;
      Grounded          : Boolean := False;
   end record;

   -- Resets vertical velocity and checks the ground below.
   procedure Initialize
     (Physics : out Physics_State;
      Player  : Player_Logic.Player_State;
      World   : Game_World.World_State);

   -- Starts a jump only when standing on solid ground.
   -- Returns True when the jump begins.
   function Jump
     (Physics : in out Physics_State;
      Player  : Player_Logic.Player_State;
      World   : Game_World.World_State) return Boolean;

   -- Advances gravity and vertical movement by one simulation tick.
   -- Collisions are checked cell by cell.
   procedure Step
     (Physics : in out Physics_State;
      Player  : in out Player_Logic.Player_State;
      World   : Game_World.World_State);

end Player_Physics;
