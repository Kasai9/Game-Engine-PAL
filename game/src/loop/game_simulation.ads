with Game_World;
with Player_Logic;
with Player_Physics;
with Game_Commands;

-- Coordinates one gameplay simulation update at a time.
-- The caller controls the fixed-timestep schedule.
package Game_Simulation is

   type Simulation_State is record
      Physics         : Player_Physics.Physics_State;
      Collected_Total : Natural := 0;
      Tick_Count      : Natural := 0;
   end record;

   -- Initializes a new gameplay session for an existing world/player.
   procedure Initialize
     (State  : out Simulation_State;
      World  : Game_World.World_State;
      Player : Player_Logic.Player_State);

   -- Performs exactly one gameplay simulation update.
   --
   -- Movement, actions, jumping, gravity, and collection are
   -- coordinated without depending on a graphics/input library.
   --
   -- The Jump_Pressed input event is consumed after processing.
   --
   -- Returns the number of objects collected during this tick.
   function Tick
     (State  : in out Simulation_State;
      World  : in out Game_World.World_State;
      Player : in out Player_Logic.Player_State;
      Input  : in out Game_Commands.Input_State) return Natural;

end Game_Simulation;
