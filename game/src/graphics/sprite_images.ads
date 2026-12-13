with Yarlib;
with Yarlib.PNG;

-- Prepares sprite artwork for the screen: decodes the PNG and fits it to
-- the size of one level tile.
--
-- Artwork larger than a tile is averaged down to the tile size once, here,
-- instead of being sampled by the graphics card on every frame. That keeps
-- detailed artwork smooth when it is drawn small. Artwork that is already
-- small (pixel art) keeps its own size and is enlarged crisply when drawn.
-- Fully transparent areas do not tint their neighbours: colors are averaged
-- in proportion to their opacity.
--
-- This package has no dependency on a window or a graphics card, so it can
-- be tested without one.
package Sprite_Images is

   -- A copy of Source fitted to Tile pixels. Each side that is larger than
   -- Tile is reduced to Tile; a side that is not larger is left unchanged.
   -- The caller owns the result.
   function Fit
     (Source : Yarlib.Bitmap;
      Tile   : Positive) return Yarlib.PNG.Bitmap_Access;

   -- Decodes the PNG at Path and fits it to Tile pixels.
   -- Ok is False, and Img null, when the file is missing or invalid.
   procedure Load_Fitted
     (Path : String;
      Tile : Positive;
      Img  : out Yarlib.PNG.Bitmap_Access;
      Ok   : out Boolean);

end Sprite_Images;
