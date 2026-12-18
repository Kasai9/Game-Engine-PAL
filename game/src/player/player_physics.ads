with Player_Logic;
with Game_World;

-- Handles vertical motion independently of rendering.
package Player_Physics is

   -- Velocities are signed subcells per simulation tick. Gravity adds
   -- subcells/tick to the velocity before each tick's displacement.
   Subcells_Per_Tile     : constant Positive := 256;
   Gravity_Acceleration  : constant Positive := 52;
   Maximum_Fall_Speed    : constant Positive := 384;
   Jump_Impulse          : constant Integer := -258;

   -- Positive Y points downward in the level map.
   type Physics_State is record
      Vertical_Velocity : Integer := 0;
      Grounded          : Boolean := False;
      -- Player.Y is the row containing the top of the one-tile body.
      -- At a positive offset the body also occupies the row below.
      Vertical_Offset   : Natural range 0 .. Subcells_Per_Tile - 1 := 0;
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

   -- The simulation uses these two phases to process contacts in travel
   -- order. Apply gravity once, then advance until Remaining reaches zero.
   procedure Begin_Step
     (Physics : in out Physics_State; Player : Player_Logic.Player_State;
      World : Game_World.World_State; Remaining : out Integer);
   procedure Advance_Footprint
     (Physics : in out Physics_State; Player : in out Player_Logic.Player_State;
      World : Game_World.World_State; Remaining : in out Integer);

end Player_Physics;
