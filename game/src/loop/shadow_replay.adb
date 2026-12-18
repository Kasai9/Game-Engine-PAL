package body Shadow_Replay is
   function Count (H : History) return Natural is (Natural (H.Saved.Length));

   procedure Start (H : in out History; Spawn : Pose) is
   begin
      H.Current.Clear;
      if H.Saved_Samples < Max_Total_Samples then
         H.Current.Append (Spawn);
      end if;
   end Start;

   procedure Record_Tick (H : in out History; Sample : Pose; Limit : Natural) is
      Length : constant Natural := Natural (H.Current.Length);
   begin
      if Count (H) < Limit and then Length <= Max_Attempt_Ticks
        and then Length + H.Saved_Samples < Max_Total_Samples
      then
         H.Current.Append (Sample);
      end if;
   end Record_Tick;

   function Seal (H : in out History; Limit : Natural) return Boolean is
   begin
      if Count (H) >= Limit or else H.Current.Is_Empty then
         return False;
      end if;
      H.Saved.Append (H.Current);
      H.Saved_Samples := H.Saved_Samples + Natural (H.Current.Length);
      H.Current.Clear;
      return True;
   end Seal;

   function At_Tick (H : History; Tick : Natural) return Poses.Vector is
      Result : Poses.Vector;
   begin
      for Track of H.Saved loop
         -- Each index is an authoritative tick. Finished tracks hold their last pose.
         Result.Append (Track (Natural'Min (Tick, Track.Last_Index)));
      end loop;
      return Result;
   end At_Tick;
end Shadow_Replay;
