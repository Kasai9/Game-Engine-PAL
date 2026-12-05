with Ada.Text_IO; use Ada.Text_IO;
with Ada.Real_Time; use Ada.Real_Time;
with Game.Frame_Loop;

procedure Frame_Loop_Test is
   package FL renames Game.Frame_Loop;
   use type FL.Frame_Duration;
   S : FL.Loop_State := FL.Initial;
   Steps : Natural;
   Alpha : FL.Frame_Duration;
   Total : Natural := 0;
   Fails : Natural := 0;
   procedure Check (Name : String; Ok : Boolean);

   procedure Check (Name : String; Ok : Boolean) is
   begin
      Put_Line ((if Ok then "PASS  " else "FAIL  ") & Name);
      if not Ok then
         Fails := Fails + 1;
      end if;
   end Check;
begin
   --  A 16 ms frame is slightly under one step: no update yet.
   FL.Tick (S, Milliseconds (16), Steps, Alpha);
   Check ("16 ms frame: 0 steps", Steps = 0);
   --  A second 16 ms frame crosses a step boundary.
   FL.Tick (S, Milliseconds (16), Steps, Alpha);
   Check ("second 16 ms frame: 1 step", Steps = 1);
   --  A 1 s stall is clamped to two steps, not sixty.
   FL.Tick (S, Seconds (1), Steps, Alpha);
   Check ("1 s stall: clamped to <= 2 steps", Steps <= FL.Max_Steps);
   Check ("accumulator below one step", FL.Accumulator (S) < FL.Step);
   --  Negative elapsed time is ignored.
   FL.Tick (S, Milliseconds (-5), Steps, Alpha);
   Check ("negative elapsed: accumulator still valid", FL.Accumulator (S) >= Time_Span_Zero);
   --  One simulated minute at 16 ms frames: step count tracks time.
   S := FL.Initial;
   for I in 1 .. 3750 loop
      FL.Tick (S, Milliseconds (16), Steps, Alpha);
      Total := Total + Steps;
      if Alpha > 1.0 then
         Fails := Fails + 1;
      end if;
   end loop;
   Check ("3750 frames of 16 ms = 60 s: about 3599 steps", Total in 3598 .. 3600);
   Check ("alpha stays in 0 .. 1", Fails = 0);
   if Fails /= 0 then
      raise Program_Error;
   end if;
end Frame_Loop_Test;
