package body Screen_Layout is

   function Choose_Tile
     (Columns, Rows           : Positive;
      Window_Width, Window_Height : Positive) return Positive
   is
      Fit : constant Positive :=
        Positive'Max (1, Positive'Min (Window_Width / Columns, Window_Height / Rows));
   begin
      return Positive'Max (Min_Tile, Positive'Min (Max_Tile, Fit));
   end Choose_Tile;

   function Axis_Offset
     (Level_Pixels  : Integer;
      Window_Pixels : Integer;
      Focus_Pixels  : Integer) return Integer
   is
      Wanted : Integer;
   begin
      if Level_Pixels <= Window_Pixels then
         return (Window_Pixels - Level_Pixels) / 2;
      end if;
      Wanted := Window_Pixels / 2 - Focus_Pixels;
      return Integer'Max (Window_Pixels - Level_Pixels, Integer'Min (0, Wanted));
   end Axis_Offset;

   function Cell_To_Pixel
     (Cell   : Integer;
      Tile   : Positive;
      Offset : Integer) return Integer
   is
   begin
      return Offset + (Cell - 1) * Tile;
   end Cell_To_Pixel;

   function Lerp
     (From, To : Integer;
      Blend    : Natural) return Integer
   is
   begin
      return From + (To - From) * Blend / 1000;
   end Lerp;

   function Precise_Pixel
     (Before, Now : Integer; Tile, Scale : Positive; Blend : Natural)
      return Integer
   is
      Weighted : constant Long_Long_Integer :=
        Long_Long_Integer (Before) * Long_Long_Integer (1000 - Blend)
        + Long_Long_Integer (Now) * Long_Long_Integer (Blend);
   begin
      return Integer (Weighted * Long_Long_Integer (Tile) / (1000 * Long_Long_Integer (Scale)));
   end Precise_Pixel;
end Screen_Layout;
