with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Bedrock.Colors; use Bedrock.Colors;
with Bedrock.Input; use Bedrock.Input;
with Game_Text;
with Game_Themes;
with Input_Bindings; use Input_Bindings;
with Yarlib.Core;
with Yarlib.Shapes; use Yarlib.Shapes;

package body Settings_Overlay is
   Theme_Row : constant := Action'Pos (Action'Last) + 1;
   Close_Row : constant := Theme_Row + 1;
   Row : Natural range 0 .. Close_Row := 0;
   Active, Capture, Dirty : Boolean := False;
   Notice : Unbounded_String;
   Accent : constant Color := (153, 237, 224, 255);

   function Pretty (S : String) return String is
      Result : String := S;
   begin
      for Ch of Result loop
         if Ch = '_' then
            Ch := ' ';
         end if;
      end loop;
      return Result;
   end Pretty;

   function Press (A : Menu_Action) return Boolean is
      B : constant Binding := Get (A);
   begin
      return Yarlib.Core.Is_Key_Pressed (B.Primary) or else
        (B.Alternate /= Key_Unknown and then Yarlib.Core.Is_Key_Pressed (B.Alternate));
   end Press;

   procedure Open is
   begin
      Active := True;
      Dirty := False;
      Row := 0;
      Capture := False;
      Notice := Null_Unbounded_String;
   end Open;
   function Is_Open return Boolean is (Active);
   function Changed return Boolean is (Dirty);

   procedure Poll is
   begin
      if Yarlib.Core.Is_Key_Pressed (Key_Escape) or else (not Capture and then Press (Back)) then
         if Capture then
            Capture := False;
            Notice := Null_Unbounded_String;
         else
            Active := False;
         end if;
      elsif Capture then
         for K in Key loop
            if K /= Key_Unknown and then Yarlib.Core.Is_Key_Pressed (K) then
               if Rebind (Action'Val (Row), K) then
                  Dirty := True;
                  Capture := False;
                  Notice := To_Unbounded_String ("BINDING UPDATED");
               else
                  Notice := To_Unbounded_String ("KEY IN USE   CHOOSE ANOTHER OR ESCAPE");
               end if;
               exit;
            end if;
         end loop;
      elsif Press (Menu_Up) or else Press (Menu_Down) then
         Row := (Row + (if Press (Menu_Up) then -1 else 1)) mod (Close_Row + 1);
         Notice := Null_Unbounded_String;
      elsif Row = Theme_Row and then (Press (Menu_Left) or else Press (Menu_Right)
                                      or else Press (Select_Item)) then
         Game_Themes.Cycle (if Press (Menu_Left) then -1 else 1);
         Dirty := Dirty or Game_Themes.Count > 1;
      elsif Press (Select_Item) then
         if Row = Close_Row then
            Active := False;
         else
            Capture := True;
            Notice := To_Unbounded_String ("PRESS A KEY   ESCAPE CANCELS");
         end if;
      end if;
   end Poll;

   procedure Draw (Limit, Shadows : Natural) is
      use Game_Text;
      X : constant Integer := 255;
      function Y (I : Natural) return Integer is (128 + I * 30);
   begin
      Draw_Rectangle (0, 0, 1280, 720, (6, 10, 18, 156));
      Draw_Rectangle (X - 30, 24, 830, 672, (18, 30, 43, 255));
      Draw ("SETTINGS", X, 48, 5);
      Draw ("CONTROLS", X, 100, 2, Accent);
      Draw ("SHADOWS REMAINING" & Natural'Image (Limit - Shadows) & " OF" & Limit'Image,
            X + 360, 100, 2, Accent);
      Draw_Rectangle (X - 8, Y (Row) - 6, 778, 28, (48, 83, 100, 255));
      Draw_Rectangle (X - 15, Y (Row) - 6, 5, 28, Accent);
      for A in Action loop
         declare
            B : constant Binding := Get (A);
            Line : constant Integer := Y (Action'Pos (A));
         begin
            Draw ((if A = Back then "MENU BACK" else Pretty (A'Image)), X, Line, 2);
            Draw (Pretty (Name (B.Primary)), X + 290, Line, 2);
            if B.Alternate /= Key_Unknown and then B.Alternate /= B.Primary then
               Draw (Pretty (Name (B.Alternate)), X + 510, Line, 2, Accent);
            end if;
         end;
      end loop;
      Draw ("THEME", X, Y (Theme_Row), 2);
      Draw (Game_Themes.Current, X + 290, Y (Theme_Row), 2);
      Draw ("CLOSE SETTINGS", X, Y (Close_Row), 2);
      if Length (Notice) > 0 then
         Draw (To_String (Notice), X, 613, 2, Accent);
      else
         Draw (Pretty (Name (Get (Select_Item).Primary)) & " TO SELECT    ESCAPE TO CLOSE",
               X, 613, 2, Accent);
      end if;
   end Draw;

   function Status return String is
     ((if Active then "OPEN" else "CLOSED") & " ROW" & Row'Image &
      " LEFT " & Name (Get (Move_Left).Primary) & " THEME " & Game_Themes.Current);
end Settings_Overlay;
