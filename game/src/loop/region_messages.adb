with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package body Region_Messages is
   procedure Reset (S : out State) is
   begin
      S := (others => <>);
   end Reset;

   function Caption (S : State) return String is (To_String (S.Text));
   function Opacity (S : State) return Natural is (S.Alpha);

   procedure Advance (S : in out State) is
   begin
      if S.Age < S.Duration then
         S.Age := S.Age + 1;
         S.Alpha := (S.Origin * (S.Duration - S.Age) + S.Target * S.Age) / S.Duration;
      end if;
      if S.Alpha = 0 and then S.Target = 0 then
         S.Text := Null_Unbounded_String;
      end if;
   end Advance;

   procedure Touch (S : in out State; World : Game_World.World_State; X, Top, Bottom : Integer) is
      Id : constant Natural := Game_World.Region_At (World, X, Top, Bottom);
   begin
      if Id = S.Region then
         return;
      end if;
      S.Region := Id;
      if Id /= 0 then
         declare
            R : constant Level_Data.Message_Region := Game_World.Message (World, Id);
         begin
            S.Duration := R.Fade;
            S.Age := 0;
            if Length (R.Text) = 0 then
               S.Origin := S.Alpha;
               S.Target := 0;
            else
               S.Text := R.Text;
               S.Origin := 0;
               S.Target := 255;
            end if;
            S.Alpha := (if R.Fade = 0 then S.Target else S.Origin);
         end;
      end if;
   end Touch;
end Region_Messages;
