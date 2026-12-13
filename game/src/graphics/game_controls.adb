with Bedrock.Input; use Bedrock.Input;
with Yarlib.Core;

package body Game_Controls is

   -- State of each control as last seen by Poll.
   Left_Down, Right_Down, Action_Down : Boolean := False;

   -- Presses since the last Fill, even if the key is already up again.
   Left_Tapped, Right_Tapped, Jump_Pending : Boolean := False;

   Quit : Boolean := False;

   procedure Poll is
      use Yarlib.Core;
   begin
      Left_Down   := Is_Key_Down (Key_A) or else Is_Key_Down (Key_Left);
      Right_Down  := Is_Key_Down (Key_D) or else Is_Key_Down (Key_Right);
      Action_Down := Is_Key_Down (Key_E) or else Is_Key_Down (Key_Left_Shift);

      Left_Tapped :=
        Left_Tapped or else Is_Key_Pressed (Key_A) or else Is_Key_Pressed (Key_Left);
      Right_Tapped :=
        Right_Tapped or else Is_Key_Pressed (Key_D) or else Is_Key_Pressed (Key_Right);
      Jump_Pending :=
        Jump_Pending or else Is_Key_Pressed (Key_Space)
        or else Is_Key_Pressed (Key_W) or else Is_Key_Pressed (Key_Up);

      if Is_Key_Pressed (Key_Q) then
         Quit := True;
      end if;
   end Poll;

   procedure Fill (Input : in out Game_Commands.Input_State) is
   begin
      Input.Left_Held := Left_Down or else Left_Tapped;
      Input.Right_Held := Right_Down or else Right_Tapped;
      Input.Action_Held := Action_Down;
      if Jump_Pending then
         Input.Jump_Pressed := True;
      end if;

      Left_Tapped := False;
      Right_Tapped := False;
      Jump_Pending := False;
   end Fill;

   function Quit_Requested return Boolean is (Quit);

end Game_Controls;
