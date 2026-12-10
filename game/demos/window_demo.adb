--  Andres's ASCII demo, drawn in a window. Same row of eleven cells:
--  walls at 0, 7 and 10, the player starts at 5, A/Left and D/Right move
--  one cell, Q or Escape quits. No Enter key: input is polled each frame
--  by the fixed-timestep loop (Game.Frame_Loop).

with Bedrock.Input;          use Bedrock.Input;
with Bedrock.Colors;         use Bedrock.Colors;
with Yarlib.Core;            use Yarlib.Core;
with Yarlib.Shapes;          use Yarlib.Shapes;
with Game.Frame_Loop;        use Game.Frame_Loop;
with Player_Logic;

procedure Window_Demo is

   Cell    : constant := 40;   --  pixels per cell
   Margin  : constant := 2;    --  gap inside each cell
   Origin  : constant := 20;   --  left edge of the row
   Row_Y   : constant := 130;  --  top edge of the row
   Obstacle : constant := 7;   --  the extra '#' the ASCII demo draws

   Hero    : Player_Logic.Player_State := (X => 5, Y => 0);
   Pending : Integer := 0;     --  latched move: -1, 0, 1
   Quit    : Boolean := False;

   function Is_Wall (X : Integer) return Boolean is
     (X = Player_Logic.Left_Wall
      or else X = Player_Logic.Right_Wall
      or else X = Obstacle);

   procedure Poll is
   begin
      if Is_Key_Pressed (Key_A) or else Is_Key_Pressed (Key_Left) then
         Pending := -1;
      end if;
      if Is_Key_Pressed (Key_D) or else Is_Key_Pressed (Key_Right) then
         Pending := 1;
      end if;
      if Is_Key_Pressed (Key_Q) or else Is_Key_Pressed (Key_Escape) then
         Quit := True;
      end if;
   end Poll;

   procedure Update (Dt : Frame_Duration) is
      pragma Unreferenced (Dt);
   begin
      if Pending /= 0 then
         Player_Logic.Move (Hero, Pending);
         Pending := 0;
      end if;
   end Update;

   procedure Draw (Alpha : Frame_Duration) is
      pragma Unreferenced (Alpha);
   begin
      Begin_Drawing;
      Clear_Background (Black);
      for X in Player_Logic.Left_Wall .. Player_Logic.Right_Wall loop
         Draw_Rectangle
           (Origin + X * Cell + Margin, Row_Y + Margin,
            Cell - 2 * Margin, Cell - 2 * Margin,
            (if Is_Wall (X) then Gray else Dark_Gray));
      end loop;
      Draw_Rectangle
        (Origin + Hero.X * Cell + Margin, Row_Y + Margin,
         Cell - 2 * Margin, Cell - 2 * Margin, Sky_Blue);
      End_Drawing;
   end Draw;

   function Done return Boolean is (Quit or else Window_Should_Close);

   procedure Run_Loop is new Game.Frame_Loop.Run (Poll, Update, Draw, Done);

begin
   Init_Window (480, 300, "player demo");
   Run_Loop;
   Close_Window;
end Window_Demo;
