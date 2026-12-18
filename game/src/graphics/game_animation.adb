with Ada.Characters.Handling;
with Player_Physics;

package body Game_Animation is
   Library : array (Clip) of Definition :=
     [Idle | Water_Fill => (1, 1, False), Walk | Push | Pull => (4, 8, True),
      Jump | Death | Rebirth => (4, 8, False), Water_Surface => (2, 4, True)];

   function Get (Kind : Clip) return Definition is (Library (Kind));
   procedure Configure (Kind : Clip; Value : Definition) is
   begin
      Library (Kind) := Value;
   end Configure;

   function Frame (Kind : Clip; Age_Ticks, Blend : Natural) return Frame_Index is
      D : Definition renames Library (Kind);
      Elapsed : constant Long_Long_Integer :=
        (Long_Long_Integer (Age_Ticks) * 1000 + Long_Long_Integer (Blend)) *
        Long_Long_Integer (D.FPS) / 12_000;
   begin
      if D.Looping then
         return 1 + Integer (Elapsed mod Long_Long_Integer (D.Frames));
      end if;
      return Integer (Long_Long_Integer'Min (Elapsed + 1, Long_Long_Integer (D.Frames)));
   end Frame;

   function Finished (Kind : Clip; Age_Ticks : Natural) return Boolean is
     (not Library (Kind).Looping and then Long_Long_Integer (Age_Ticks) * Long_Long_Integer (Library (Kind).FPS)
       >= Long_Long_Integer (Library (Kind).Frames) * 12);

   function Jump_Frame (Velocity : Integer; Landed : Boolean) return Frame_Index is
      Phase : constant Natural := (if Landed then 3
        elsif Velocity < -Player_Physics.Gravity_Acceleration then 0
        elsif Velocity <= Player_Physics.Gravity_Acceleration then 1 else 2);
   begin
      return 1 + Phase * (Library (Jump).Frames - 1) / 3;
   end Jump_Frame;

   function Relative_File (Kind : Clip; Index : Frame_Index) return String is
      Number : constant String := Index'Image;
      Digits_Text : constant String := (if Index < 10 then "0" else "") &
        Number (Number'First + 1 .. Number'Last);
   begin
      case Kind is
         when Idle => return "player.png";
         when Water_Fill => return "water_fill.png";
         when Water_Surface => return "water_surface_" & Digits_Text & ".png";
         when others => return "animations/" & Ada.Characters.Handling.To_Lower (Kind'Image)
           & "/" & Digits_Text & ".png";
      end case;
   end Relative_File;
end Game_Animation;
