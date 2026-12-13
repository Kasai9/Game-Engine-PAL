with Ada.Command_Line;
with Ada.Text_IO;
with Screen_Layout;

-- Tests the screen geometry used by the graphical frontend: tile size,
-- camera placement and gliding between simulation ticks.
procedure Test_Screen_Layout is

   use Ada.Text_IO;
   use Screen_Layout;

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

begin
   Put_Line ("SCREEN LAYOUT TESTS");
   New_Line;

   -- Tile size
   Check ("menu level (20 x 6) in a 1280 x 720 window uses the largest tile",
          Choose_Tile (20, 6, 1280, 720) = Max_Tile);
   Check ("a 40 x 20 level is limited by the window width",
          Choose_Tile (40, 20, 1280, 720) = 32);
   Check ("a 30 x 24 level is limited by the window height",
          Choose_Tile (30, 24, 1280, 720) = 30);
   Check ("a tiny level does not get a tile larger than the maximum",
          Choose_Tile (4, 3, 1280, 720) = Max_Tile);
   Check ("a huge level does not get a tile smaller than the minimum",
          Choose_Tile (200, 100, 1280, 720) = Min_Tile);

   -- Camera
   Check ("a level the size of the window sits at the edge",
          Axis_Offset (1280, 1280, 640) = 0);
   Check ("a smaller level is centred",
          Axis_Offset (1000, 1280, 500) = 140);
   Check ("a smaller level ignores where the player is",
          Axis_Offset (1000, 1280, 20) = Axis_Offset (1000, 1280, 980));
   Check ("a larger level follows the player",
          Axis_Offset (3000, 1280, 1500) = -860);
   Check ("the camera stops at the level's start",
          Axis_Offset (3000, 1280, 100) = 0);
   Check ("the camera stops at the level's end",
          Axis_Offset (3000, 1280, 2900) = 1280 - 3000);

   -- Cells and gliding
   Check ("the first cell starts at the offset", Cell_To_Pixel (1, 64, 0) = 0);
   Check ("cells are one tile apart", Cell_To_Pixel (3, 64, 10) = 138);
   Check ("a glide at 0 is the start", Lerp (0, 64, 0) = 0);
   Check ("a glide at 1000 is the end", Lerp (0, 64, 1000) = 64);
   Check ("a glide at 500 is halfway", Lerp (0, 64, 500) = 32);
   Check ("a glide works backwards", Lerp (64, 0, 250) = 48);
   Check ("an object that did not move does not drift", Lerp (10, 10, 700) = 10);

   New_Line;
   if Failures = 0 then
      Put_Line ("ALL SCREEN LAYOUT TESTS PASSED");
   else
      Put_Line (Natural'Image (Failures) & " screen layout check(s) failed.");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Test_Screen_Layout;
