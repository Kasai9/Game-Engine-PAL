package Game_Animation is
   type Clip is (Idle, Walk, Jump, Push, Pull, Death, Rebirth, Water_Surface, Water_Fill);
   subtype Frame_Index is Positive range 1 .. 99;
   type Definition is record
      Frames : Frame_Index;
      FPS : Positive range 1 .. 60;
      Looping : Boolean;
   end record;
   function Get (Kind : Clip) return Definition;
   procedure Configure (Kind : Clip; Value : Definition);
   function Frame (Kind : Clip; Age_Ticks, Blend : Natural) return Frame_Index;
   function Finished (Kind : Clip; Age_Ticks : Natural) return Boolean;
   function Jump_Frame (Velocity : Integer; Landed : Boolean) return Frame_Index;
   function Relative_File (Kind : Clip; Index : Frame_Index) return String;
end Game_Animation;
