with Bedrock; use Bedrock;
with Bedrock.Buffers; use Bedrock.Buffers;
with Bedrock.Colors; use Bedrock.Colors;
with Bitmap_Font;
with Yarlib;
with Yarlib.Textures;

package body Game_Text is
   Atlas : Yarlib.Texture;

   procedure Initialize is
      Sheet : Image := Make (96 * 6, 8);
   begin
      for Code in 32 .. 126 loop
         declare
            G : constant Bitmap_Font.Glyph := Bitmap_Font.Letter (Character'Val (Code));
         begin
            for Row in G'Range loop
               for Col in 1 .. 5 loop
                  if G (Row)(Col) = '#' then
                     Set (Sheet, (Code - 32) * 6 + Col - 1, Row - 1, White);
                  end if;
               end loop;
            end loop;
         end;
      end loop;
      Atlas := Yarlib.Textures.Load_Texture (Sheet);
   end Initialize;

   procedure Draw (Text : String; X, Y : Integer; Scale : Positive;
                   Ink : Color := White) is
      Pen : Integer := X;
   begin
      for Ch of Text loop
         if Ch in '!' .. '~' then
            Yarlib.Textures.Draw_Texture_Pro
              (Atlas, (Scalar ((Character'Pos (Ch) - 32) * 6), 0.0, 5.0, 7.0),
               (Scalar (Pen), Scalar (Y), Scalar (5 * Scale), Scalar (7 * Scale)),
               (0.0, 0.0), 0.0, Ink);
         end if;
         Pen := Pen + 6 * Scale;
      end loop;
   end Draw;
end Game_Text;
