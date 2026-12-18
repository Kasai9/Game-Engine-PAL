with Ada.Command_Line;
with Ada.Text_IO;
with Bedrock.Buffers; use Bedrock.Buffers;
with Bedrock.Colors;  use Bedrock.Colors;
with Sprite_Images;
with Yarlib.PNG;

-- Tests fitting sprite artwork to the tile size, and loading the real
-- production sprites. Run from the repository root.
procedure Test_Sprite_Images is

   use Ada.Text_IO;
   use type Yarlib.PNG.Bitmap_Access;

   Failures : Natural := 0;

   procedure Check (Name : String; Condition : Boolean) is
   begin
      if Condition then
         Put_Line ("PASS  " & Name);
      else
         Put_Line ("FAIL  " & Name);
         Failures := Failures + 1;
      end if;
   end Check;

   Gray : constant Color := (R => 100, G => 100, B => 100, A => 255);
   Red  : constant Color := (R => 255, G => 0, B => 0, A => 255);
   Blue : constant Color := (R => 0, G => 0, B => 255, A => 255);

   -- The 13 production sprites in game/assets/sprites.
   type Name_Access is access constant String;
   Sprite_Names : constant array (1 .. 13) of Name_Access :=
     [new String'("brick_wall"), new String'("ground"), new String'("player"),
      new String'("key"), new String'("start_door"), new String'("exit_door"),
      new String'("enemy"), new String'("water"), new String'("wooden_crate"),
      new String'("spikes"), new String'("goal"), new String'("switch_on"),
      new String'("switch_off")];

begin
   Put_Line ("SPRITE IMAGE TESTS");
   New_Line;

   -- Reducing artwork
   declare
      Source : constant Yarlib.Bitmap := Make (4, 4, Gray);
      Fitted : constant Yarlib.PNG.Bitmap_Access := Sprite_Images.Fit (Source, 2);
   begin
      Check ("a 4 x 4 sprite fitted to 2 is 2 x 2",
             Width (Fitted.all) = 2 and then Height (Fitted.all) = 2);
      Check ("averaging a flat color keeps the color", Get (Fitted.all, 1, 1) = Gray);
   end;

   -- Columns alternate red and blue, so every 2 x 2 block mixes them equally.
   declare
      Source : Yarlib.Bitmap := Make (4, 4, Red);
   begin
      for Y in 0 .. 3 loop
         Set (Source, 1, Y, Blue);
         Set (Source, 3, Y, Blue);
      end loop;
      declare
         Fitted : constant Yarlib.PNG.Bitmap_Access := Sprite_Images.Fit (Source, 2);
      begin
         Check ("a block of two red and two blue pixels averages to purple",
                Get (Fitted.all, 0, 0) = (R => 128, G => 0, B => 128, A => 255)
                and then Get (Fitted.all, 1, 1) = (R => 128, G => 0, B => 128, A => 255));
      end;
   end;

   -- Transparent pixels must not darken the color around them.
   declare
      Source : Yarlib.Bitmap := Make (4, 4, Transparent);
   begin
      Set (Source, 0, 0, Red);
      declare
         Fitted : constant Yarlib.PNG.Bitmap_Access := Sprite_Images.Fit (Source, 2);
         Result : constant Color := Get (Fitted.all, 0, 0);
      begin
         Check ("one opaque red pixel among three clear ones stays pure red",
                Result.R = 255 and then Result.G = 0 and then Result.B = 0);
         Check ("and its opacity is a quarter", Result.A = 64);
         Check ("a block with nothing in it stays fully clear",
                Get (Fitted.all, 1, 1) = Transparent);
      end;
   end;

   -- Small artwork is kept, not enlarged.
   declare
      Source : constant Yarlib.Bitmap := Make (8, 8, Gray);
      Fitted : constant Yarlib.PNG.Bitmap_Access := Sprite_Images.Fit (Source, 64);
   begin
      Check ("an 8 x 8 sprite stays 8 x 8 for a 64 pixel tile",
             Width (Fitted.all) = 8 and then Height (Fitted.all) = 8);
      Check ("and keeps its pixels", Get (Fitted.all, 7, 7) = Gray);
   end;

   declare
      Source : constant Yarlib.Bitmap := Make (8, 4, Gray);
      Fitted : constant Yarlib.PNG.Bitmap_Access := Sprite_Images.Fit (Source, 4);
   begin
      Check ("each side is reduced on its own",
             Width (Fitted.all) = 4 and then Height (Fitted.all) = 4);
   end;

   -- Real files
   declare
      Img : Yarlib.PNG.Bitmap_Access;
      Ok  : Boolean;
   begin
      Sprite_Images.Load_Fitted ("game/assets/sprites/player.png", 64, Img, Ok);
      Check ("the production player sprite loads", Ok and then Img /= null);
      if Ok and then Img /= null then
         Check ("and is fitted to a 64 pixel tile",
                Width (Img.all) = 64 and then Height (Img.all) = 64);
      end if;

      Sprite_Images.Load_Fitted ("game/assets/sprites/player.png", 200, Img, Ok);
      Check ("a tile larger than the artwork leaves it at 128 x 128",
             Ok and then Img /= null
             and then Width (Img.all) = 128 and then Height (Img.all) = 128);

      Sprite_Images.Load_Fitted ("game/assets/sprites/no_such_sprite.png", 64, Img, Ok);
      Check ("a missing file is reported, not raised", not Ok and then Img = null);

      Sprite_Images.Load_Fitted ("tests/game/fixtures/reference_menu.txt", 64, Img, Ok);
      Check ("a file that is not a PNG is rejected", not Ok and then Img = null);
   end;

   for Name of Sprite_Names loop
      declare
         Img : Yarlib.PNG.Bitmap_Access;
         Ok  : Boolean;
      begin
         Sprite_Images.Load_Fitted ("game/assets/sprites/" & Name.all & ".png", 48, Img, Ok);
         Check ("production sprite " & Name.all & " decodes",
                Ok and then Img /= null and then Width (Img.all) = 48);
      end;
   end loop;

   New_Line;
   if Failures = 0 then
      Put_Line ("ALL SPRITE IMAGE TESTS PASSED");
   else
      Put_Line (Natural'Image (Failures) & " sprite image check(s) failed.");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Test_Sprite_Images;
