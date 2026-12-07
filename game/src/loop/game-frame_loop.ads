--  Fixed-timestep game loop. No Float, no Duration accumulation.
--
--  Time is carried in Ada.Real_Time.Time_Span (exact integer ticks), so
--  nothing drifts. Frame_Duration is the fixed-point type the game sees
--  (Update's dt, Draw's interpolation factor): delta 1 microsecond.

with Ada.Real_Time; use Ada.Real_Time;

package Game.Frame_Loop is

   type Frame_Duration is delta 0.000_001 range 0.0 .. 1.0
     with Small => 0.000_001;
   --  Precision: 1 microsecond. Range: one second.

   Step    : constant Time_Span := Microseconds (16_667);
   Step_Dt : constant Frame_Duration := 0.016_667;
   --  About 59.99 Hz. (0.016 s would be 62.5 Hz.)

   Max_Steps : constant := 2;
   --  Most Update calls in one tick. Follows from the clamp below.

   type Loop_State is private;

   function Initial return Loop_State;

   function Accumulator (S : Loop_State) return Time_Span;

   procedure Tick
     (S       : in out Loop_State;
      Elapsed : Time_Span;
      Steps   : out Natural;
      Alpha   : out Frame_Duration)
     with Post => Steps <= Max_Steps
                  and then Accumulator (S) < Step;
   --  Pure: takes the elapsed time, so a test can feed fake frames.
   --  Elapsed is clamped to 0 .. 2 * Step, which is what prevents the
   --  spiral of death. Alpha is the fraction of a step left over.

   procedure Advance
     (S     : in out Loop_State;
      Last  : in out Time;
      Steps : out Natural;
      Alpha : out Frame_Duration);
   --  Thin wrapper: reads Ada.Real_Time.Clock, calls Tick.

   generic
      with procedure Poll;
      with procedure Update (Dt : Frame_Duration);
      with procedure Draw (Alpha : Frame_Duration);
      with function Done return Boolean;
   procedure Run;
   --  Until Done: Advance, Update Steps times, Draw once.

private

   type Loop_State is record
      Acc : Time_Span := Time_Span_Zero;
   end record
     with Type_Invariant => Acc >= Time_Span_Zero and then Acc < Step;

end Game.Frame_Loop;
