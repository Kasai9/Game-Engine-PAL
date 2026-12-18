with Ada.Containers.Vectors;

package Shadow_Replay is
   type Motion is (Idle, Walk, Jump, Push, Pull);
   type Pose is record
      X, Y : Integer := 1;
      Offset : Natural := 0;
      Facing : Integer range -1 .. 1 := 1;
      Action : Motion := Idle;
   end record;
   package Poses is new Ada.Containers.Vectors (Natural, Pose);

   Max_Attempt_Ticks : constant := 3_600;
   Max_Total_Samples : constant := 65_536;
   type History is private;
   procedure Start (H : in out History; Spawn : Pose);
   procedure Record_Tick (H : in out History; Sample : Pose; Limit : Natural);
   function Seal (H : in out History; Limit : Natural) return Boolean;
   function At_Tick (H : History; Tick : Natural) return Poses.Vector;
   function Count (H : History) return Natural;

private
   package Tracks is new Ada.Containers.Vectors (Positive, Poses.Vector, Poses."=");
   type History is record
      Saved : Tracks.Vector;
      Current : Poses.Vector;
      Saved_Samples : Natural := 0;
   end record;
end Shadow_Replay;
