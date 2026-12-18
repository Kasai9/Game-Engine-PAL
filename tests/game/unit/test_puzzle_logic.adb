with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with Game_Commands;
with Game_Render_View;
with Game_Simulation;
with Game_World; use Game_World;
with Level_Data;
with Player_Logic;
with Prefab_Registry;
with Shadow_Replay;

procedure Test_Puzzle_Logic (World : in out World_State) is
   Level : Level_Data.Level_Map;
   Ok : Boolean;
   Error : Unbounded_String;
   Player : Player_Logic.Player_State;
   State : Game_Simulation.Simulation_State;
   Input : Game_Commands.Input_State;
   Crate, Toggle_Switch, Or_Gate : Entity_Id := 1;
   use type Prefab_Registry.Object_Type;

   procedure Check (Condition : Boolean; Label : String) is
   begin
      if not Condition then
         raise Program_Error with Label;
      end if;
      Put_Line ("PASS: " & Label);
   end Check;

   function Open (X : Positive) return Boolean is (not Is_Blocked (World, X, 2));
   procedure Touch (X : Positive) is
   begin
      Update_Switches (World, X, 2, 2);
   end Touch;

   procedure Check_Gates (A, B : Boolean) is
   begin
      Check (Open (12) = (A and B) and then Open (15) = (A and B)
             and then Open (13) = (A or B) and then Open (14) = not (A or B),
             "AND, shared AND, OR and NOR for " & A'Image & ", " & B'Image);
   end Check_Gates;

   procedure Tick is
      N : constant Natural := Game_Simulation.Tick (State, World, Player, Input);
      pragma Unreferenced (N);
   begin
      null;
   end Tick;
begin
   Level_Data.Load ("tests/game/fixtures/puzzle_logic.txt", Level, Ok, Error);
   if not Ok then
      raise Program_Error with To_String (Error);
   end if;
   Initialize (World, Level);
   Player_Logic.Spawn (Player, World);
   for I in 1 .. Entity_Count (World) loop
      declare
         E : constant Entity_State := Get_Entity (World, Entity_Id (I));
      begin
         if E.Kind = Prefab_Registry.Wooden_Crate then
            Crate := E.Id;
         elsif E.X = 3 and then E.Kind = Prefab_Registry.Switch then
            Toggle_Switch := E.Id;
         elsif E.X = 13 and then E.Kind = Prefab_Registry.Gate_Door then
            Or_Gate := E.Id;
         end if;
      end;
   end loop;
   Check_Gates (False, True);
   Touch (1);
   Check_Gates (False, False);
   Touch (3);
   Touch (3);
   Check_Gates (True, False);
   Check (Game_Render_View.Sprite_Name
            (Game_Render_View.Get_Item (World, Player, Positive (Toggle_Switch) + 1))
          = "switch_on", "Toggle has one entry edge and uses the ON sprite");
   Touch (4);
   Check_Gates (True, True);
   Touch (1);
   Check_Gates (True, False);
   Touch (3);
   Check_Gates (False, False);
   Touch (5);
   Touch (1);
   Touch (5);
   Check (Open (19), "ONCE remains active on later visits");
   Check (not Open (17), "Configured switches do not open default gates");
   Touch (6);
   Touch (8);
   Touch (6);
   Check (Open (17) and then not Open (13), "Unassigned switches OR independently");
   Touch (8);
   Check (not Open (17), "Last default switch OFF closes the default gate");

   Set_Entity_Position (World, Crate, 4, 2);
   Touch (1);
   Check_Gates (False, True);
   Set_Entity_Position (World, Crate, 13, 2);
   Touch (1);
   Check (not Get_Entity (World, Or_Gate).Active,
          "A closing gate stays open while a crate occupies it");
   Set_Entity_Position (World, Crate, 22, 2);
   Touch (13);
   Check (Open (13), "Closing gate waits for a crate and then the player to clear");
   Touch (1);
   Check (not Open (13), "Gate closes when the doorway clears");

   Reset (World);
   Check_Gates (False, True);
   Check (not Open (17) and then not Open (19), "Reset restores default and ONCE states");
   Player := (11, 2);
   Game_Simulation.Initialize (State, World, Player);
   Input.Right_Held := True;
   Tick;
   Check (Player.X = 11, "Closed gate blocks normal simulation movement");
   Player := (3, 2);
   Input.Right_Held := False;
   Tick;
   Set_Entity_Position (World, Crate, 4, 2);
   Player := (11, 2);
   Input.Right_Held := True;
   Tick;
   Check (Player.X = 12, "Open gate permits normal simulation movement");
   Reset (World);
   declare
      Actors : Shadow_Replay.Poses.Vector;
      procedure Sample (Col : Positive) is
      begin
         Actors.Clear;
         Actors.Append (Shadow_Replay.Pose'(X => Col, Y => 2, others => <>));
         Set_Shadows (World, Actors);
         Touch (1);
      end Sample;
   begin
      Sample (3);
      Sample (3);
      Check (Open (13), "replay toggles once while standing on the switch");
      Sample (5);
      Sample (3);
      Check (not Open (13) and then Open (19), "reentry toggles again and ONCE stays active");
      Sample (13);
      Check (not Open (13) and then Shadows (World).First_Element.X = 13,
             "recorded path continues through a gate that is closed to the live player");
   end;
end Test_Puzzle_Logic;
