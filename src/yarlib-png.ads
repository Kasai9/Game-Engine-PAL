--  PNG files: write a Bitmap (screenshots) and read one back (sprites).
--
--  Save is small on purpose. It writes uncompressed (stored deflate
--  blocks), so it needs no zlib; files are large but every viewer on
--  every OS opens them.
--
--  Load reads what artists and tools actually produce: deflate-compressed
--  data, all five scanline filters, every colour type (grey, RGB, palette,
--  grey with alpha, RGBA), bit depths 1, 2, 4, 8 and 16, transparency from
--  an alpha channel or a tRNS chunk, and Adam7 interlacing. Chunk CRCs and
--  the zlib checksum are verified.
--
--     Yarlib.PNG.Save (Screenshot, "shot.png", Ok);
--     Yarlib.PNG.Load ("sprite.png", Img, Ok);

package Yarlib.PNG is

   type Bitmap_Access is access Bitmap;

   procedure Save (Img : Bitmap; File : String; Ok : out Boolean);

   procedure Load (File : String; Img : out Bitmap_Access; Ok : out Boolean);
   --  Img is a new bitmap the caller owns (free it with
   --  Ada.Unchecked_Deallocation once it has been uploaded to a texture).
   --  Ok is False, and Img null, when the file is missing, is not a PNG,
   --  is corrupt or truncated, or has more than 16,777,216 pixels (4096 by
   --  4096) or a side longer than 8192 pixels.
   --  Nothing is raised for a bad file.

end Yarlib.PNG;
