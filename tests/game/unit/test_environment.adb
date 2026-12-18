with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with Game_Commands;
with Game_Actions;
with Game_Simulation; use Game_Simulation;
with Game_World; use Game_World;
with Level_Data;
with Player_Logic;
with Player_Physics;
with Prefab_Registry; use Prefab_Registry;

procedure Test_Environment (World : in out World_State) is
   Level : Level_Data.Level_Map;
   Player : Player_Logic.Player_State;
   State : Simulation_State;
   Input : Game_Commands.Input_State;
   Ok : Boolean;
   Error : Unbounded_String;
   Pickups : Natural;
   Crate : Entity_Id := 1;

   procedure Check (Condition : Boolean; Label : String) is
   begin
      if not Condition then
         raise Program_Error with Label;
      end if;
      Put_Line ("PASS: " & Label);
   end Check;

   procedure Start_At (X, Y : Positive) is
   begin
      Reset (World);
      Player := (X, Y);
      Initialize (State, World, Player);
      Game_Commands.Clear (Input);
   end Start_At;

   procedure Advance is
   begin
      Pickups := Tick (State, World, Player, Input);
   end Advance;

   procedure Fast_Fall (X : Positive; Top : Positive; Offset : Natural) is
   begin
      Start_At (X, Top);
      State.Physics.Vertical_Offset := Offset;
      State.Physics.Vertical_Velocity := Player_Physics.Maximum_Fall_Speed;
      Advance;
   end Fast_Fall;
begin
   Level_Data.Load ("tests/game/fixtures/environment.txt", Level, Ok, Error);
   if not Ok then
      raise Program_Error with To_String (Error);
   end if;
   Game_World.Initialize (World, Level);
   for I in 1 .. Entity_Count (World) loop
      if Get_Entity (World, Entity_Id (I)).Kind = Wooden_Crate then
         Crate := Entity_Id (I);
      end if;
   end loop;

   Start_At (8, 8);
   Pickups := Game_Actions.Move_Player (World, Player, 7);
   Check (Pickups = 0 and then Player.X = 2 and then Player.Y = 8,
          "Multi-cell horizontal action stops and respawns at the first spike");
   Start_At (2, 8);
   Input.Right_Held := True;
   Advance;
   Advance;
   Input.Action_Held := True;
   Advance;
   Check (State.Collected_Total = 1 and then Get_Entity (World, Crate).X = 6
          and then not Is_Blocked (World, 13, 8), "Switch, key and push change the world");
   Player.X := 11;
   Input.Jump_Pressed := True;
   Advance;
   Check (Player.X = 2 and then Player.Y = 8 and then State.Physics.Grounded
          and then State.Physics.Vertical_Velocity = 0 and then State.Physics.Vertical_Offset = 0,
          "Horizontal floor-spike contact respawns before jump movement");
   Check (Pickups = 0 and then State.Collected_Total = 0 and then State.Tick_Count = 0
          and then not Input.Jump_Pressed and then State.Previous_Direction = 0
          and then Get_Entity (World, Crate).X = 5 and then Touches (World, Key_Item, 4, 8, 8)
          and then Is_Blocked (World, 13, 8), "Respawn restores objects, gates, pickups and input timing");

   Start_At (15, 8);
   Input.Jump_Pressed := True;
   Advance;
   Check (Player.Y = 7 and then Player.X = 15, "Jump approaches the ceiling spikes");
   Advance;
   Check (Player.X = 2 and then Player.Y = 8, "Ceiling spike W respawns on ascent");

   Fast_Fall (14, 2, 240);
   Check (Player.X = 2 and then State.Tick_Count = 0, "Fast fall cannot skip spikes between grid rows");
   Fast_Fall (16, 2, 240);
   Check (Player.Y = 4 and then Pickups = 1, "Fast fall collects a key between grid rows");
   Fast_Fall (18, 3, 0);
   Check (Player.Y = 4 and then State.Physics.Vertical_Offset = 128
          and then not Is_Blocked (World, 18, 5), "Falling onto a switch opens the next row during the same sweep");

   Start_At (6, 8);
   Input.Right_Held := True;
   declare
      Expected : constant array (1 .. 8) of Positive := [7, 7, 8, 8, 9, 9, 10, 11];
   begin
      for X of Expected loop
         Advance;
         Check (Player.X = X, "Dry/wet walking at tick" & State.Tick_Count'Image);
      end loop;
   end;
   Start_At (7, 8);
   Set_Entity_Position (World, Crate, 8, 8);
   Input.Right_Held := True;
   Input.Action_Held := True;
   Advance;
   Advance;
   Check (Player.X = 8 and then Get_Entity (World, Crate).X = 9, "Wet push respects repeat timing");
   Advance;
   Check (Player.X = 9 and then Get_Entity (World, Crate).X = 10, "Wet push repeats with player and crate together");
   Input.Right_Held := False;
   Input.Left_Held := True;
   Advance;
   Advance;
   Check (Player.X = 8 and then Get_Entity (World, Crate).X = 9,
          "Reversing in water pulls immediately and holds the wet cadence");

   declare
      use type Player_Physics.Physics_State;
      Dry : array (1 .. 9) of Player_Physics.Physics_State;
      Dry_Y : array (Dry'Range) of Integer;
   begin
      Start_At (16, 8);
      Input.Jump_Pressed := True;
      for T in Dry'Range loop
         Advance;
         Dry (T) := State.Physics;
         Dry_Y (T) := Player.Y;
      end loop;
      Start_At (8, 8);
      Input.Jump_Pressed := True;
      for T in Dry'Range loop
         Advance;
         Check (State.Physics = Dry (T) and then Player.Y = Dry_Y (T),
                "Water preserves the dry jump on tick" & T'Image);
      end loop;
   end;

   Level_Data.Load ("tests/game/fixtures/configured_puzzle.txt", Level, Ok, Error);
   if not Ok then
      raise Program_Error with To_String (Error);
   end if;
   Game_World.Initialize (World, Level);
   Restart (State, World, Player);
   Game_Commands.Clear (Input);
   Input.Right_Held := True;
   declare
      Expected : constant array (1 .. 11) of Positive := [3, 3, 4, 4, 4, 4, 5, 5, 6, 6, 7];
   begin
      for X of Expected loop
         Advance;
         Check (Player.X = X, "Configured dry/wet cadence on tick" & State.Tick_Count'Image);
      end loop;
   end;
   Check (State.Collected_Total = 1 and then not Is_Blocked (World, 7, 5)
          and then Get_Settings (World).Shadow_Limit = 3,
          "Configured puzzle opens its gate and collects the key");
   Player := (16, 5);
   Input.Right_Held := False;
   Advance;
   Input.Right_Held := True;
   Advance;
   Check (Player.X = 2 and then Player.Y = 5 and then State.Collected_Total = 0
          and then State.Walk_Ticks_Per_Cell = 2 and then State.Water_Walk_Ticks_Per_Cell = 4
          and then Is_Blocked (World, 7, 5) and then Get_Settings (World).Shadow_Limit = 3,
          "Spike restart restores configured defaults and initial puzzle states");
end Test_Environment;
