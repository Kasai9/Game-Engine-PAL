with Game_Commands;

-- Translates the keyboard into Game_Commands.Input_State.
--
-- The window loop runs several times for every gameplay tick, and a short
-- tap on a key can begin and end between two ticks. Poll therefore runs
-- every frame and remembers each key press; Fill hands the remembered
-- state to the simulation at the next tick, so a tap is never lost and a
-- jump request is delivered exactly once.
--
--   Left / right   A or Left arrow, D or Right arrow (held)
--   Jump           Space, W or Up arrow                (one request per press)
--   Action         E or Left Shift                     (held: push and pull)
--   Quit           Q (Escape also closes the window)
--
-- Only the window's own keyboard state is read, so the same code works on
-- every platform the window library supports. A different input source,
-- such as a hardware controller, replaces this package and nothing else.
package Game_Controls is

   -- Reads the keyboard. Call once per frame.
   procedure Poll;

   -- Sets Input from what Poll has seen since the last Fill, then forgets
   -- the one-time events. Call once per gameplay tick, before the tick.
   procedure Fill (Input : in out Game_Commands.Input_State);

   -- True after Q has been pressed.
   function Quit_Requested return Boolean;

end Game_Controls;
