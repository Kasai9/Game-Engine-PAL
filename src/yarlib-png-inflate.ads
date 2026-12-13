--  Deflate decompression (RFC 1951) for the PNG decoder.
--
--  Stored, fixed-Huffman and dynamic-Huffman blocks, read straight from
--  the format. The caller sizes Output from the image header, so nothing
--  grows and nothing is allocated here.

with Ada.Streams; use Ada.Streams;

private package Yarlib.PNG.Inflate is

   procedure Inflate
     (Input  : Stream_Element_Array;
      Output : out Stream_Element_Array;
      Count  : out Stream_Element_Offset;
      Used   : out Stream_Element_Offset;
      Ok     : out Boolean);
   --  Input is a raw deflate stream (no zlib header). Count is the number
   --  of bytes written to Output, Used the number of Input bytes consumed.
   --  Ok is False for corrupt data and when Output is too small.

end Yarlib.PNG.Inflate;
