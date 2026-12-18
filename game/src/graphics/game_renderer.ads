with Game_World;
with Player_Logic;
with Game_Simulation;

-- Draws the game from Game_Render_View.
--
-- The renderer keeps a copy of what the simulation looked like after the
-- last two gameplay ticks and draws between them, so objects glide from
-- cell to cell instead of jumping. It never changes the world, the player,
-- or the simulation, and it contains no game rules: whether a wall blocks
-- or a crate moves is decided by Game_Simulation, and the picture follows.
--
-- Draws map entities, independent replays, the live player, effects and keys.
-- The demo draws message and settings text after the world.
package Game_Renderer is

   -- Chooses the tile size and camera for the loaded level and takes the
   -- first snapshot. Call once, after the window is open and the player
   -- has been spawned.
   procedure Initialize
     (World         : Game_World.World_State;
      Player        : Player_Logic.Player_State;
      Window_Width  : Positive;
      Window_Height : Positive;
      Vertical_Offset : Natural := 0);

   -- Records the state after a gameplay tick. Call after every
   -- Game_Simulation.Tick.
   procedure Snapshot
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State;
      Vertical_Offset : Natural := 0; Snap : Boolean := False);

   function Player_Pixel_Y (Blend : Natural) return Integer;

   -- The game uses this overload for precise position, animation and reset events.
   procedure Snapshot (World : Game_World.World_State; Player : Player_Logic.Player_State;
                       State : Game_Simulation.Simulation_State);
   function Animation_Status return String;

   -- Draws the current frame. Call between Begin_Drawing and End_Drawing.
   -- Blend says how far the next tick has progressed, in thousandths
   -- (0 shows the previous tick, 1000 the latest). Collected is the number
   -- of items the player holds.
   procedure Draw
     (Blend     : Natural;
      Collected : Natural)
     with Pre => Blend <= 1000;

   -- The tile size chosen for this level, in pixels.
   function Tile_Size return Positive;

end Game_Renderer;
