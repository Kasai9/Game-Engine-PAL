-- Converts keyboard or controller input into game commands.
-- This package does not depend on a rendering or input library.
package Game_Commands is

   -- Describes the controls currently supplied by the input system.
   -- Jump_Pressed represents a new jump request, not a held key.
   type Input_State is record
      Left_Held    : Boolean := False;
      Right_Held   : Boolean := False;
      Jump_Pressed : Boolean := False;
      Action_Held  : Boolean := False;
      Shadow_Pressed, Restart_Pressed, Interact_Pressed : Boolean := False;
   end record;

   -- One simulation command generated from the input state.
   type Game_Command is record
      Move_Direction : Integer range -1 .. 1 := 0;
      Jump_Requested : Boolean := False;
      Action_Held    : Boolean := False;
   end record;

   -- Converts the current input state into a game command.
   -- Opposing horizontal inputs cancel each other.
   function Build_Command
     (Input : Input_State) return Game_Command;

   -- Consumes a jump request without releasing held controls.
   procedure Consume_Jump
     (Input : in out Input_State);

   -- Releases all controls and clears pending requests.
   procedure Clear
     (Input : out Input_State);

end Game_Commands;
