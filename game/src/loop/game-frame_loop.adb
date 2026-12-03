package body Game.Frame_Loop is

   function Initial return Loop_State is (Acc => Time_Span_Zero);

   function Accumulator (S : Loop_State) return Time_Span is (S.Acc);

   procedure Tick
     (S       : in out Loop_State;
      Elapsed : Time_Span;
      Steps   : out Natural;
      Alpha   : out Frame_Duration)
   is
      Clamped : constant Time_Span :=
        (if Elapsed < Time_Span_Zero then Time_Span_Zero
         elsif Elapsed > 2 * Step then 2 * Step
         else Elapsed);
   begin
      S.Acc := S.Acc + Clamped;
      Steps := 0;
      while S.Acc >= Step loop
         S.Acc := S.Acc - Step;
         Steps := Steps + 1;
      end loop;
      Alpha := Frame_Duration (To_Duration (S.Acc) / To_Duration (Step));
   end Tick;

   procedure Advance
     (S     : in out Loop_State;
      Last  : in out Time;
      Steps : out Natural;
      Alpha : out Frame_Duration)
   is
      Now : constant Time := Clock;
   begin
      Tick (S, Now - Last, Steps, Alpha);
      Last := Now;
   end Advance;

   procedure Run is
      S     : Loop_State := Initial;
      Last  : Time := Clock;
      Steps : Natural;
      Alpha : Frame_Duration;
   begin
      while not Done loop
         Poll;
         Advance (S, Last, Steps, Alpha);
         for I in 1 .. Steps loop
            Update (Step_Dt);
         end loop;
         Draw (Alpha);
      end loop;
   end Run;

end Game.Frame_Loop;
