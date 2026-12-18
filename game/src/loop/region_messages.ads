with Ada.Strings.Unbounded;
with Game_World;
with Level_Data;

package Region_Messages is
   type State is private;
   procedure Reset (S : out State);
   procedure Touch (S : in out State; World : Game_World.World_State; X, Top, Bottom : Integer);
   procedure Advance (S : in out State);
   function Caption (S : State) return String;
   function Opacity (S : State) return Natural;

private
   type State is record
      Region : Natural := 0;
      Text : Ada.Strings.Unbounded.Unbounded_String;
      Age, Duration : Level_Data.Fade_Duration := 0;
      Alpha, Origin, Target : Natural range 0 .. 255 := 0;
   end record;
end Region_Messages;
