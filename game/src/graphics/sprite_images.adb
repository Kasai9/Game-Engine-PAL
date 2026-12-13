with Ada.Unchecked_Deallocation;
with Bedrock.Buffers; use Bedrock.Buffers;
with Bedrock.Colors;  use Bedrock.Colors;

package body Sprite_Images is

   procedure Free is new Ada.Unchecked_Deallocation
     (Yarlib.Bitmap, Yarlib.PNG.Bitmap_Access);

   function Fit
     (Source : Yarlib.Bitmap;
      Tile   : Positive) return Yarlib.PNG.Bitmap_Access
   is
      -- Width and Height of Bedrock.Buffers fail for an image one pixel wide
      -- or tall, so the size is read from the discriminants instead.
      Source_Width  : constant Positive := Natural (Source.Width) + 1;
      Source_Height : constant Positive := Natural (Source.Height) + 1;
      Out_Width     : constant Positive := Positive'Min (Source_Width, Tile);
      Out_Height    : constant Positive := Positive'Min (Source_Height, Tile);
   begin
      if Out_Width = Source_Width and then Out_Height = Source_Height then
         return new Yarlib.Bitmap'(Source);
      end if;

      declare
         Result : constant Yarlib.PNG.Bitmap_Access :=
           new Yarlib.Bitmap (Height => Row (Out_Height - 1), Width => Column (Out_Width - 1));
      begin
         for Y in 0 .. Out_Height - 1 loop
            declare
               Y_First : constant Natural := Y * Source_Height / Out_Height;
               Y_Last  : constant Natural :=
                 Natural'Max (Y_First + 1, (Y + 1) * Source_Height / Out_Height) - 1;
            begin
               for X in 0 .. Out_Width - 1 loop
                  declare
                     X_First : constant Natural := X * Source_Width / Out_Width;
                     X_Last  : constant Natural :=
                       Natural'Max (X_First + 1, (X + 1) * Source_Width / Out_Width) - 1;
                     Pixels  : constant Long_Long_Integer :=
                       Long_Long_Integer ((X_Last - X_First + 1) * (Y_Last - Y_First + 1));
                     R_Sum, G_Sum, B_Sum, A_Sum : Long_Long_Integer := 0;
                  begin
                     for Source_Y in Y_First .. Y_Last loop
                        for Source_X in X_First .. X_Last loop
                           declare
                              C : constant Color := Source.Data (Row (Source_Y), Column (Source_X));
                              A : constant Long_Long_Integer := Long_Long_Integer (C.A);
                           begin
                              R_Sum := R_Sum + Long_Long_Integer (C.R) * A;
                              G_Sum := G_Sum + Long_Long_Integer (C.G) * A;
                              B_Sum := B_Sum + Long_Long_Integer (C.B) * A;
                              A_Sum := A_Sum + A;
                           end;
                        end loop;
                     end loop;

                     if A_Sum = 0 then
                        Result.Data (Row (Y), Column (X)) := Transparent;
                     else
                        Result.Data (Row (Y), Column (X)) :=
                          (R => Channel ((R_Sum + A_Sum / 2) / A_Sum),
                           G => Channel ((G_Sum + A_Sum / 2) / A_Sum),
                           B => Channel ((B_Sum + A_Sum / 2) / A_Sum),
                           A => Channel ((A_Sum + Pixels / 2) / Pixels));
                     end if;
                  end;
               end loop;
            end;
         end loop;
         return Result;
      end;
   end Fit;

   procedure Load_Fitted
     (Path : String;
      Tile : Positive;
      Img  : out Yarlib.PNG.Bitmap_Access;
      Ok   : out Boolean)
   is
      Decoded : Yarlib.PNG.Bitmap_Access;
   begin
      Img := null;
      Yarlib.PNG.Load (Path, Decoded, Ok);
      if Ok then
         Img := Fit (Decoded.all, Tile);
         Free (Decoded);
      end if;
   end Load_Fitted;

end Sprite_Images;
