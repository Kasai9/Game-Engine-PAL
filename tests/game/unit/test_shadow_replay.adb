with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Game_Commands;
with Game_Simulation; use Game_Simulation;
with Game_World; use Game_World;
with Level_Data;
with Player_Logic;
with Prefab_Registry;
with Shadow_Replay; use Shadow_Replay;

procedure Test_Shadow_Replay (World : in out World_State) is
   Level : Level_Data.Level_Map;
   Ok : Boolean;
   Error : Unbounded_String;
   S : Simulation_State;
   P : Player_Logic.Player_State;
   Keys : Game_Commands.Input_State;
   Track : array (0 .. 11) of Pose;
   procedure Tick_Once is
      N : constant Natural := Tick (S, World, P, Keys);
      pragma Unreferenced (N);
   begin
      null;
   end Tick_Once;
   procedure Check (Condition : Boolean; Reason : String) is
   begin
      if not Condition then
         raise Program_Error with Reason;
      end if;
   end Check;
begin
   Level_Data.Load ("tests/game/fixtures/shadow_lab.txt", Level, Ok, Error);
   Check (Ok, To_String (Error));
   Game_World.Initialize (World, Level);
   Restart (S, World, P);
   Check (Get_Settings (World).Shadow_Limit = 2, "default limit");
   Track (0) := S.Actor;
   Keys.Jump_Pressed := True;
   for I in 1 .. 11 loop
      Keys.Right_Held := I <= 2;
      Tick_Once;
      Track (I) := S.Actor;
   end loop;
   Check (Track (1).Offset > 0, "record fractional jump");
   Keys.Shadow_Pressed := True;
   Tick_Once;
   Check (Shadows (World).Element (0) = Track (0) and then S.Tick_Count = 0, "rewind to spawn");
   for I in 1 .. 11 loop
      Tick_Once;
      Check (Shadows (World).Element (0) = Track (I), "exact replay at tick" & I'Image);
   end loop;
   Check (not Is_Blocked (World, 6, 4), "shadow holds gate");
   Keys.Shadow_Pressed := True;
   Tick_Once;
   for I in 1 .. 13 loop
      Tick_Once;
   end loop;
   Check (Shadows (World).Element (0) = Track (11) and then Shadows (World).Element (1).X = 2,
          "independent recordings hold their final poses");
   Keys.Shadow_Pressed := True;
   Keys.Right_Held := True;
   Tick_Once;
   Tick_Once;
   Check (P.X = 4 and then Count (S.Replay) = 2, "capacity and horizontal passage");
   Keys.Right_Held := False;
   P.Y := 2;
   for I in 1 .. 8 loop
      Tick_Once;
   end loop;
   Check (P.Y = 3 and then S.Physics.Grounded, "land on shadow");
   Keys.Jump_Pressed := True;
   Tick_Once;
   Check (P.Y = 2 and then not S.Physics.Grounded, "jump from shadow");
   P := (10, 4);
   Tick_Once;
   Check (S.Event = Hazard_Death and then P.X = 2 and then Count (S.Replay) = 2
          and then Shadows (World).Element (0) = Track (0), "death retains and rewinds shadows");
   Keys.Restart_Pressed := True;
   Tick_Once;
   Check (Count (S.Replay) = 0 and then Shadows (World).Is_Empty and then Is_Blocked (World, 6, 4),
          "full restart restores world and slots");
   declare
      H : History;
   begin
      Start (H, Track (0));
      Check (not Seal (H, 0), "zero slots");
      Record_Tick (H, Track (1), 1);
      Check (Seal (H, 1), "one slot");
      Start (H, Track (0));
      Check (not Seal (H, 1), "one slot exhausted");
      for I in 1 .. Max_Attempt_Ticks + 5 loop
         Record_Tick (H, (X => I, others => <>), 2);
      end loop;
      Check (Seal (H, 2) and then At_Tick (H, Max_Attempt_Ticks + 10).Element (1).X =
             Max_Attempt_Ticks, "bounded recording holds its final stored tick");
   end;

   -- The live player earns the key and pushes a crate. Replaying that
   -- path through the restored objects must leave both available.
   Level_Data.Load ("tests/game/fixtures/reference_menu.txt", Level, Ok, Error);
   Check (Ok, To_String (Error));
   Game_World.Initialize (World, Level);
   Restart (S, World, P);
   Keys := (Right_Held => True, others => <>);
   for I in 1 .. 6 loop
      Tick_Once;
   end loop;
   Keys := (Jump_Pressed => True, others => <>);
   for I in 1 .. 9 loop
      Tick_Once;
   end loop;
   Keys := (Right_Held => True, Action_Held => True, others => <>);
   Tick_Once;
   Tick_Once;
   Check (S.Collected_Total = 1 and then Touches (World, Prefab_Registry.Wooden_Crate, 12, 5, 5),
          "recorded run collected and pushed");
   Keys := (Shadow_Pressed => True, others => <>);
   Tick_Once;
   for I in 1 .. 17 loop
      Tick_Once;
   end loop;
   Check (S.Collected_Total = 0 and then Touches (World, Prefab_Registry.Key_Item, 9, 3, 3)
          and then Touches (World, Prefab_Registry.Wooden_Crate, 11, 5, 5),
          "replay leaves the restored key and crate for the live player");
end Test_Shadow_Replay;
