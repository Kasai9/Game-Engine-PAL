with Bedrock.Input; use Bedrock.Input;
with Input_Bindings; use Input_Bindings;
with Yarlib.Core;

package body Game_Controls is
   Pending, Held : array (Play_Action) of Boolean := [others => False];
   Quit_Latched : Boolean := False;
   Suppressed : Key_Set := [others => False];

   function Available (K : Key) return Boolean is
     (K /= Key_Unknown and then not Suppressed (K));

   function Pressed (A : Action) return Boolean is
      B : constant Binding := Get (A);
   begin
      return (Available (B.Primary) and then Yarlib.Core.Is_Key_Pressed (B.Primary)) or else
        (Available (B.Alternate) and then Yarlib.Core.Is_Key_Pressed (B.Alternate));
   end Pressed;

   procedure Poll is
   begin
      for K in Key loop
         if not Yarlib.Core.Is_Key_Down (K) then
            Suppressed (K) := False;
         end if;
      end loop;
      for A in Play_Action loop
         declare
            B : constant Binding := Get (A);
         begin
            Held (A) := (Available (B.Primary) and then Yarlib.Core.Is_Key_Down (B.Primary))
              or else (Available (B.Alternate) and then Yarlib.Core.Is_Key_Down (B.Alternate));
            Pending (A) := Pending (A) or else Pressed (A);
         end;
      end loop;
      Quit_Latched := Quit_Latched or else Pending (Quit);
   end Poll;

   procedure Flush is
   begin
      for K in Key loop
         Suppressed (K) := Yarlib.Core.Is_Key_Down (K);
      end loop;
      Pending := [others => False];
      Held := [others => False];
   end Flush;

   procedure Fill (Input : in out Game_Commands.Input_State) is
   begin
      Input.Left_Held := Held (Move_Left) or Pending (Move_Left);
      Input.Right_Held := Held (Move_Right) or Pending (Move_Right);
      Input.Action_Held := Held (Interact) or Pending (Interact);
      Input.Interact_Pressed := Pending (Interact);
      Input.Jump_Pressed := Pending (Jump);
      Input.Shadow_Pressed := Pending (Create_Shadow);
      Input.Restart_Pressed := Pending (Restart);
      Pending := [others => False];
   end Fill;

   function Quit_Requested return Boolean is (Quit_Latched);
end Game_Controls;
