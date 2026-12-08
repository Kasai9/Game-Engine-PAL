package body Game_Commands is

   -- Converts device-independent input into a gameplay command.
   function Build_Command
     (Input : Input_State) return Game_Command
   is
      Result : Game_Command;
   begin
      -- Opposing inputs cancel one another.
      if Input.Left_Held and then not Input.Right_Held then
         Result.Move_Direction := -1;
      elsif Input.Right_Held and then not Input.Left_Held then
         Result.Move_Direction := 1;
      else
         Result.Move_Direction := 0;
      end if;

      Result.Jump_Requested := Input.Jump_Pressed;
      Result.Action_Held := Input.Action_Held;

      return Result;
   end Build_Command;

   -- Clears a jump event after the simulation consumes it.
   procedure Consume_Jump
     (Input : in out Input_State)
   is
   begin
      Input.Jump_Pressed := False;
   end Consume_Jump;

   -- Restores a neutral input state.
   procedure Clear
     (Input : out Input_State)
   is
   begin
      Input := (others => False);
   end Clear;

end Game_Commands;
