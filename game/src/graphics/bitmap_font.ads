package Bitmap_Font is
   type Glyph is array (Positive range 1 .. 7) of String (1 .. 5);
   function Letter (Ch : Character) return Glyph;
end Bitmap_Font;
