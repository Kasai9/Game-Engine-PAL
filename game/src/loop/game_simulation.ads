with Game_World;
with Player_Logic;
with Player_Physics;
with Game_Commands;
with Level_Data;
with Shadow_Replay;
with Region_Messages;

-- Coordinates one gameplay simulation update at a time.
-- The caller controls the fixed-timestep schedule.
package Game_Simulation is

   Default_Walk_Ticks_Per_Cell : constant Positive := Level_Data.Default_Walk_Ticks;

   type Tick_Event is (Started, Advanced, Shadow_Created, Full_Restart, Hazard_Death);
   type Simulation_State is record
      Replay : Shadow_Replay.History;
      Message : Region_Messages.State;
      Actor, Death_Pose : Shadow_Replay.Pose;
      Event : Tick_Event := Started;
      Physics         : Player_Physics.Physics_State;
      Collected_Total : Natural := 0;
      Tick_Count      : Natural := 0;
      -- Set after Initialize to tune held walks, pushes and pulls.
      Walk_Ticks_Per_Cell : Positive := Default_Walk_Ticks_Per_Cell;
      Water_Walk_Ticks_Per_Cell : Positive := Level_Data.Default_Water_Walk_Ticks;
      Previous_Direction  : Integer range -1 .. 1 := 0;
      Walk_Wait_Ticks     : Natural := 0;
      Last_Walk_Tick      : Natural := 0;
   end record;

   -- Initializes a new gameplay session for an existing world/player.
   procedure Initialize
     (State  : out Simulation_State;
      World  : Game_World.World_State;
      Player : Player_Logic.Player_State);

   -- Full restart clears attempt history as well as the world.
   procedure Restart
     (State : out Simulation_State; World : in out Game_World.World_State;
      Player : out Player_Logic.Player_State);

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
