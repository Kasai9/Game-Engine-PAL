with Ada.Characters.Handling;
with Ada.Directories;

with Bedrock.Buffers;
with Bedrock.Colors;

with Sprite_Assets;
with Yarlib;
with Yarlib.PNG;

package body Sprite_Placeholder is

   use Bedrock.Buffers;
   use Bedrock.Colors;

   type Glyph is array (Positive range 1 .. 7) of String (1 .. 5);

   Blank : constant Glyph :=
     (others => "     ");

   function Letter (Ch : Character) return Glyph is
   begin
      case Ada.Characters.Handling.To_Upper (Ch) is
         when 'A' =>
            return (" ### ", "#   #", "#   #", "#####",
                    "#   #", "#   #", "#   #");
         when 'B' =>
            return ("#### ", "#   #", "#   #", "#### ",
                    "#   #", "#   #", "#### ");
         when 'C' =>
            return (" ####", "#    ", "#    ", "#    ",
                    "#    ", "#    ", " ####");
         when 'D' =>
            return ("#### ", "#   #", "#   #", "#   #",
                    "#   #", "#   #", "#### ");
         when 'E' =>
            return ("#####", "#    ", "#    ", "#### ",
                    "#    ", "#    ", "#####");
         when 'F' =>
            return ("#####", "#    ", "#    ", "#### ",
                    "#    ", "#    ", "#    ");
         when 'G' =>
            return (" ####", "#    ", "#    ", "#  ##",
                    "#   #", "#   #", " ####");
         when 'H' =>
            return ("#   #", "#   #", "#   #", "#####",
                    "#   #", "#   #", "#   #");
         when 'I' =>
            return ("#####", "  #  ", "  #  ", "  #  ",
                    "  #  ", "  #  ", "#####");
         when 'J' =>
            return ("#####", "    #", "    #", "    #",
                    "    #", "#   #", " ### ");
         when 'K' =>
            return ("#   #", "#  # ", "# #  ", "##   ",
                    "# #  ", "#  # ", "#   #");
         when 'L' =>
            return ("#    ", "#    ", "#    ", "#    ",
                    "#    ", "#    ", "#####");
         when 'M' =>
            return ("#   #", "## ##", "# # #", "#   #",
                    "#   #", "#   #", "#   #");
         when 'N' =>
            return ("#   #", "##  #", "# # #", "#  ##",
                    "#   #", "#   #", "#   #");
         when 'O' =>
            return (" ### ", "#   #", "#   #", "#   #",
                    "#   #", "#   #", " ### ");
         when 'P' =>
            return ("#### ", "#   #", "#   #", "#### ",
                    "#    ", "#    ", "#    ");
         when 'Q' =>
            return (" ### ", "#   #", "#   #", "#   #",
                    "# # #", "#  # ", " ## #");
         when 'R' =>
            return ("#### ", "#   #", "#   #", "#### ",
                    "# #  ", "#  # ", "#   #");
         when 'S' =>
            return (" ####", "#    ", "#    ", " ### ",
                    "    #", "    #", "#### ");
         when 'T' =>
            return ("#####", "  #  ", "  #  ", "  #  ",
                    "  #  ", "  #  ", "  #  ");
         when 'U' =>
            return ("#   #", "#   #", "#   #", "#   #",
                    "#   #", "#   #", " ### ");
         when 'V' =>
            return ("#   #", "#   #", "#   #", "#   #",
                    " # # ", " # # ", "  #  ");
         when 'W' =>
            return ("#   #", "#   #", "#   #", "# # #",
                    "# # #", "## ##", "#   #");
         when 'X' =>
            return ("#   #", "#   #", " # # ", "  #  ",
                    " # # ", "#   #", "#   #");
         when 'Y' =>
            return ("#   #", "#   #", " # # ", "  #  ",
                    "  #  ", "  #  ", "  #  ");
         when 'Z' =>
            return ("#####", "    #", "   # ", "  #  ",
                    " #   ", "#    ", "#####");
         when '0' =>
            return (" ### ", "#   #", "#  ##", "# # #",
                    "##  #", "#   #", " ### ");
         when '1' =>
            return ("  #  ", " ##  ", "# #  ", "  #  ",
                    "  #  ", "  #  ", "#####");
         when '2' =>
            return (" ### ", "#   #", "    #", "   # ",
                    "  #  ", " #   ", "#####");
         when '3' =>
            return ("#### ", "    #", "    #", " ### ",
                    "    #", "    #", "#### ");
         when '4' =>
            return ("#   #", "#   #", "#   #", "#####",
                    "    #", "    #", "    #");
         when '5' =>
            return ("#####", "#    ", "#    ", "#### ",
                    "    #", "    #", "#### ");
         when '6' =>
            return (" ### ", "#    ", "#    ", "#### ",
                    "#   #", "#   #", " ### ");
         when '7' =>
            return ("#####", "    #", "   # ", "  #  ",
                    " #   ", " #   ", " #   ");
         when '8' =>
            return (" ### ", "#   #", "#   #", " ### ",
                    "#   #", "#   #", " ### ");
         when '9' =>
            return (" ### ", "#   #", "#   #", " ####",
                    "    #", "    #", " ### ");
         when '_' =>
            return ("     ", "     ", "     ", "     ",
                    "     ", "     ", "#####");
         when ' ' =>
            return Blank;
         when others =>
            return ("#####", "    #", "   # ", "  #  ",
                    "  #  ", "     ", "  #  ");
      end case;
   end Letter;

   procedure Rectangle
     (Img : in out Yarlib.Bitmap;
      X, Y, W, H : Integer;
      Ink : Color)
   is
      Left_Edge : constant Integer :=
        Integer'Max (0, X);
      Top_Edge : constant Integer :=
        Integer'Max (0, Y);
      Right_Edge : constant Integer :=
        Integer'Min (Width (Img) - 1, X + W - 1);
      Bottom_Edge : constant Integer :=
        Integer'Min (Height (Img) - 1, Y + H - 1);
   begin
      if W <= 0 or else H <= 0
        or else Left_Edge > Right_Edge
        or else Top_Edge > Bottom_Edge
      then
         return;
      end if;

      for Row in Top_Edge .. Bottom_Edge loop
         for Col in Left_Edge .. Right_Edge loop
            Set (Img, Col, Row, Ink);
         end loop;
      end loop;
   end Rectangle;

   procedure Draw_Character
     (Img : in out Yarlib.Bitmap;
      Ch : Character;
      X, Y : Integer;
      Scale : Positive)
   is
      Pattern : constant Glyph := Letter (Ch);
   begin
      for Row in Pattern'Range loop
         for Col in Pattern (Row)'Range loop
            if Pattern (Row) (Col) = '#' then
               Rectangle
                 (Img,
                  X + (Col - 1) * Scale,
                  Y + (Row - 1) * Scale,
                  Scale, Scale, Black);
            end if;
         end loop;
      end loop;
   end Draw_Character;

   procedure Centered_Text
     (Img : in out Yarlib.Bitmap;
      Value : String;
      Y : Integer;
      Scale : Positive)
   is
      Char_Step : constant Integer := 6 * Scale;
      Total_Width : constant Integer :=
        (if Value'Length = 0 then 0
         else Value'Length * Char_Step - Scale);
      X : Integer :=
        (Placeholder_Width - Total_Width) / 2;
   begin
      for Ch of Value loop
         Draw_Character (Img, Ch, X, Y, Scale);
         X := X + Char_Step;
      end loop;
   end Centered_Text;

   procedure Draw_Label
     (Img : in out Yarlib.Bitmap;
      Key : String)
   is
      Max_Chars_Per_Line : constant Positive := 16;
      Line_Count : constant Positive :=
        (Key'Length + Max_Chars_Per_Line - 1) /
        Max_Chars_Per_Line;
      First_Character : Integer;
      Last_Character : Integer;
   begin
      Centered_Text (Img, "MISSING", 13, 2);
      Centered_Text (Img, "SPRITE", 35, 2);

      for Line in 0 .. Line_Count - 1 loop
         First_Character :=
           Key'First + Line * Max_Chars_Per_Line;
         Last_Character :=
           Integer'Min
             (Key'Last,
              First_Character + Max_Chars_Per_Line - 1);

         Centered_Text
           (Img,
            Ada.Characters.Handling.To_Upper
              (Key (First_Character .. Last_Character)),
            76 + Line * 15,
            1);
      end loop;
   end Draw_Label;

   procedure Create_Missing_Sprite
     (Sprite_Key : String;
      Ok         : out Boolean)
   is
      Img : Yarlib.Bitmap :=
        Make (Placeholder_Width, Placeholder_Height, Magenta);
      Saved : Boolean := False;
   begin
      Ok := False;

      if not Sprite_Assets.Is_Valid_Sprite_Key (Sprite_Key) then
         return;
      end if;

      declare
         Path : constant String :=
           Sprite_Assets.Sprite_Path (Sprite_Key);
         Directory : constant String :=
           Ada.Directories.Containing_Directory (Path);
      begin
         if Ada.Directories.Exists (Path) then
            return;
         end if;

         -- Create the sprite directory if necessary.
         if not Ada.Directories.Exists (Directory) then
            Ada.Directories.Create_Path (Directory);
         end if;

         -- Draw the black border.
         Rectangle
           (Img, 0, 0, Placeholder_Width, 4, Black);
         Rectangle
           (Img, 0, Placeholder_Height - 4,
            Placeholder_Width, 4, Black);
         Rectangle
           (Img, 0, 0, 4, Placeholder_Height, Black);
         Rectangle
           (Img, Placeholder_Width - 4, 0,
            4, Placeholder_Height, Black);

         Draw_Label (Img, Sprite_Key);

         -- Do not intentionally replace an existing asset.
         if Ada.Directories.Exists (Path) then
            return;
         end if;

         Yarlib.PNG.Save (Img, Path, Saved);
         Ok := Saved;
      end;
   exception
      when others =>
         Ok := False;
   end Create_Missing_Sprite;

end Sprite_Placeholder;
