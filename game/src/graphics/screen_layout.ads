-- Screen geometry for the graphical frontend: how large a level tile is,
-- where the level sits in the window, and where an object is between two
-- simulation ticks. Pure integer arithmetic with no dependency on the
-- window, the renderer, or the game state, so it can be tested directly.
package Screen_Layout is

   Min_Tile : constant := 24;
   Max_Tile : constant := 64;

   -- The tile size, in pixels, at which a Columns by Rows level fits in the
   -- window, limited to Min_Tile .. Max_Tile. A level too large to fit even
   -- at Min_Tile is scrolled by the camera.
   function Choose_Tile
     (Columns, Rows           : Positive;
      Window_Width, Window_Height : Positive) return Positive;

   -- Where the level's top or left edge falls on screen along one axis.
   -- A level smaller than the window is centred. A larger level follows
   -- Focus (a pixel position inside the level) and stops at its edges.
   function Axis_Offset
     (Level_Pixels  : Integer;
      Window_Pixels : Integer;
      Focus_Pixels  : Integer) return Integer;

   -- The pixel at which a 1-based grid cell starts.
   function Cell_To_Pixel
     (Cell   : Integer;
      Tile   : Positive;
      Offset : Integer) return Integer;

   -- A point Blend thousandths of the way from From to To.
   function Lerp
     (From, To : Integer;
      Blend    : Natural) return Integer
     with Pre => Blend <= 1000;

   -- Interpolate zero-based world subcells before rounding to screen pixels.
   function Precise_Pixel
     (Before, Now : Integer; Tile, Scale : Positive; Blend : Natural)
      return Integer with Pre => Blend <= 1000;

end Screen_Layout;
