with Game_World;
with Player_Logic;

-- Draws the game from Game_Render_View.
--
-- The renderer keeps a copy of what the simulation looked like after the
-- last two gameplay ticks and draws between them, so objects glide from
-- cell to cell instead of jumping. It never changes the world, the player,
-- or the simulation, and it contains no game rules: whether a wall blocks
-- or a crate moves is decided by Game_Simulation, and the picture follows.
--
-- Drawing order: background, the level's own objects in render-view order,
-- the player last, then the heads-up display (one key icon per collected
-- item, because the window library cannot draw text yet).
package Game_Renderer is

   -- Chooses the tile size and camera for the loaded level and takes the
   -- first snapshot. Call once, after the window is open and the player
   -- has been spawned.
   procedure Initialize
     (World         : Game_World.World_State;
      Player        : Player_Logic.Player_State;
      Window_Width  : Positive;
      Window_Height : Positive);

   -- Records the state after a gameplay tick. Call after every
   -- Game_Simulation.Tick.
   procedure Snapshot
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State);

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
