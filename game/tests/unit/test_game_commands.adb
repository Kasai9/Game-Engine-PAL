with Ada.Text_IO;
with Game_Commands;

procedure Test_Game_Commands is

   use Ada.Text_IO;

   Input   : Game_Commands.Input_State;
   Command : Game_Commands.Game_Command;
   Failed  : Boolean := False;

   procedure Check
     (Condition : Boolean;
      Message   : String)
   is
   begin
      if Condition then
         Put_Line ("PASS: " & Message);
      else
         Put_Line ("FAIL: " & Message);
         Failed := True;
      end if;
   end Check;

begin
   -- All controls start in the neutral state.
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Move_Direction = 0,
      "Default input has no horizontal movement");

   Check
     (not Command.Jump_Requested,
      "Default input has no jump request");

   Check
     (not Command.Action_Held,
      "Default input has no action");

   -- Left movement.
   Input.Left_Held := True;
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Move_Direction = -1,
      "Holding left produces direction -1");

   -- Both directions cancel.
   Input.Right_Held := True;
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Move_Direction = 0,
      "Opposing horizontal inputs cancel");

   -- Releasing left allows right movement.
   Input.Left_Held := False;
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Move_Direction = 1,
      "Holding right produces direction 1");

   -- A jump request is independent of movement.
   Input.Jump_Pressed := True;
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Jump_Requested,
      "Jump press produces a jump request");

   Check
     (Command.Move_Direction = 1,
      "Jump does not cancel horizontal movement");

   -- Consuming a jump preserves held controls.
   Game_Commands.Consume_Jump (Input);
   Command := Game_Commands.Build_Command (Input);

   Check
     (not Command.Jump_Requested,
      "Consumed jump request does not repeat");

   Check
     (Command.Move_Direction = 1,
      "Consuming jump preserves horizontal input");

   -- Action can be held alongside directional movement.
   Input.Action_Held := True;
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Action_Held,
      "Holding action produces an action command");

   Check
     (Command.Move_Direction = 1,
      "Action and horizontal movement coexist");

   -- Jump and action can occur in the same input state.
   Input.Jump_Pressed := True;
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Action_Held and then Command.Jump_Requested,
      "Jump and action can be requested together");

   -- Releasing action does not release other controls.
   Input.Action_Held := False;
   Command := Game_Commands.Build_Command (Input);

   Check
     (not Command.Action_Held
      and then Command.Move_Direction = 1,
      "Releasing action preserves movement");

   -- Releasing movement produces direction zero.
   Input.Right_Held := False;
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Move_Direction = 0,
      "Releasing directional controls stops movement");

   -- Clearing input resets every control and request.
   Input.Left_Held := True;
   Input.Right_Held := True;
   Input.Jump_Pressed := True;
   Input.Action_Held := True;

   Game_Commands.Clear (Input);
   Command := Game_Commands.Build_Command (Input);

   Check
     (not Input.Left_Held
      and then not Input.Right_Held
      and then not Input.Jump_Pressed
      and then not Input.Action_Held,
      "Clear releases all input controls");

   Check
     (Command.Move_Direction = 0
      and then not Command.Jump_Requested
      and then not Command.Action_Held,
      "Clear produces a neutral game command");

   -- Confirm a fresh jump request can be made afterward.
   Input.Jump_Pressed := True;
   Command := Game_Commands.Build_Command (Input);

   Check
     (Command.Jump_Requested,
      "A new jump request works after clearing");

   if Failed then
      raise Program_Error with
        "Game command tests failed";
   end if;

   Put_Line ("All game command tests passed.");

end Test_Game_Commands;
