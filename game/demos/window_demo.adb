with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Real_Time;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Bedrock.Input;
with Game.Frame_Loop;
with Game_Commands;
with Game_Controls;
with Input_Bindings;
with Game_Paths;
with Game_Text;
with Bedrock.Colors;
with Region_Messages;
with Game_Themes;
with PAL_Preferences;
with Settings_Overlay;
with Game_Renderer;
with Game_Simulation;
with Game_World;
with Level_Data;
with Player_Logic;
with Sprite_Textures;
with Shadow_Replay;
with Yarlib.Core;
with Yarlib.PNG;
with Yarlib.Shapes;

-- The graphical Game Engine PAL demo.
--
-- Loads a level file, runs the real gameplay simulation, and draws it with
-- the level's PNG sprites. This program contains no game rules. Walls,
-- crates, keys, gravity and jumping are all decided by Game_Simulation;
-- the window only turns key presses into Game_Commands.Input_State and
-- draws what Game_Render_View reports.
--
--    window_demo [LEVEL] [--frames N] [--shot FILE] [--script EVENTS]
--
--    LEVEL    A level file. Default: game/levels/menu.txt
--    --frames Run N frames and exit, one loop step per frame, so a run is
--             repeatable (for automated checks).
--    --shot   Save the last frame as a PNG when the run ends.
--    --script Key events for automated runs, as KEY+FRAME (press) or
--             KEY-FRAME (release), separated by commas. Example:
--             d+10,d-40,space+60,space-61
--
-- Gameplay and settings controls are defined by Input_Bindings.
procedure Window_Demo is

   use Ada.Text_IO;

   Window_Width  : constant := 1280;
   Window_Height : constant := 720;

   -- The window loop runs 60 steps per second. Gameplay moves in whole
   -- grid cells, so one gameplay tick is taken every Ticks_Per_Step loop
   -- steps: 60 / 5 = 12 ticks per second. Drawing glides between ticks.
   Steps_Per_Tick : constant := 5;

   type World_Access is access Game_World.World_State;

   -- Large (one entity slot per map cell), so it lives on the heap.
   World : constant World_Access := new Game_World.World_State;

   Level  : Level_Data.Level_Map;
   Player : Player_Logic.Player_State;
   Sim    : Game_Simulation.Simulation_State;
   Input  : Game_Commands.Input_State;

   Level_File   : Ada.Strings.Unbounded.Unbounded_String :=
     Ada.Strings.Unbounded.To_Unbounded_String (Game_Paths.Root_Marker);
   Frame_Limit  : Natural := 0;
   Shot_File    : Ada.Strings.Unbounded.Unbounded_String;
   Script_Text  : Ada.Strings.Unbounded.Unbounded_String;

   Frame_Number : Natural := 0;
   Step_Count   : Natural := 0;
   Last_Blend   : Natural := 0;
   Started      : constant Ada.Real_Time.Time := Ada.Real_Time.Clock;

   -- A scripted key event for automated runs.
   type Script_Event is record
      Frame : Natural;
      Key   : Bedrock.Input.Key;
      Down  : Boolean;
   end record;

   Script       : array (1 .. 256) of Script_Event;
   Script_Count : Natural := 0;

   function Image (N : Natural) return String;
   function Key_Named (Name : String; Key : out Bedrock.Input.Key) return Boolean;
   procedure Parse_Script (Text : String);
   procedure Parse_Arguments (Ok : out Boolean);
   procedure Poll;
   procedure Update (Dt : Game.Frame_Loop.Frame_Duration);
   procedure Draw (Alpha : Game.Frame_Loop.Frame_Duration);
   function Done return Boolean;
   procedure Run_Loop is new Game.Frame_Loop.Run
     (Poll => Poll, Update => Update, Draw => Draw, Done => Done);

   function Image (N : Natural) return String is
      Text : constant String := Natural'Image (N);
   begin
      return Text (Text'First + 1 .. Text'Last);
   end Image;

   function Key_Named (Name : String; Key : out Bedrock.Input.Key) return Boolean is
      use Bedrock.Input;
   begin
      if Name = "shift" then
         Key := Key_Left_Shift;
      elsif Name = "enter" then
         Key := Key_Return;
      else
         Key := Bedrock.Input.Key'Value ("KEY_" & Name);
      end if;
      return Key /= Key_Unknown;
   exception
      when Constraint_Error => return False;
   end Key_Named;

   -- "d+10,d-40,space+60" -> three scripted events.
   procedure Parse_Script (Text : String) is
      First : Natural := Text'First;
   begin
      while First <= Text'Last loop
         declare
            Last : Natural := First;
            Mark : Natural;
         begin
            while Last <= Text'Last and then Text (Last) /= ',' loop
               Last := Last + 1;
            end loop;
            Mark := First;
            while Mark < Last and then Text (Mark) /= '+' and then Text (Mark) /= '-' loop
               Mark := Mark + 1;
            end loop;
            if Mark = First or else Mark = Last or else Script_Count = Script'Last then
               raise Constraint_Error with "bad script event '" & Text (First .. Last - 1) & "'";
            end if;
            Script_Count := Script_Count + 1;
            if not Key_Named (Text (First .. Mark - 1), Script (Script_Count).Key) then
               raise Constraint_Error with "unknown key '" & Text (First .. Mark - 1) & "'";
            end if;
            Script (Script_Count).Down := Text (Mark) = '+';
            Script (Script_Count).Frame := Natural'Value (Text (Mark + 1 .. Last - 1));
            First := Last + 1;
         end;
      end loop;
   end Parse_Script;

   procedure Parse_Arguments (Ok : out Boolean) is
      use Ada.Command_Line;
      use Ada.Strings.Unbounded;
      I : Positive := 1;
   begin
      Ok := True;
      while I <= Argument_Count loop
         declare
            Arg : constant String := Argument (I);
         begin
            if Arg = "--frames" and then I < Argument_Count then
               Frame_Limit := Natural'Value (Argument (I + 1));
               I := I + 2;
            elsif Arg = "--shot" and then I < Argument_Count then
               Shot_File := To_Unbounded_String (Argument (I + 1));
               I := I + 2;
            elsif Arg = "--script" and then I < Argument_Count then
               Script_Text := To_Unbounded_String (Argument (I + 1));
               I := I + 2;
            elsif Arg'Length > 0 and then Arg (Arg'First) /= '-' then
               Level_File := To_Unbounded_String (Arg);
               I := I + 1;
            else
               Put_Line ("usage: window_demo [LEVEL] [--frames N] [--shot FILE] [--script EVENTS]");
               Ok := False;
               return;
            end if;
         end;
      end loop;
      Parse_Script (To_String (Script_Text));
   exception
      when others =>
         Put_Line ("usage: window_demo [LEVEL] [--frames N] [--shot FILE] [--script EVENTS]");
         Ok := False;
   end Parse_Arguments;

   procedure Save_Changes is
   begin
      if Settings_Overlay.Changed and then Frame_Limit = 0
        and then not PAL_Preferences.Save (PAL_Preferences.Config_Directory)
      then
         Put_Line (Standard_Error, "Settings are active for this session. Could not save preferences.");
      end if;
   end Save_Changes;

   -- Once per frame: scripted key events (automated runs only), then
   -- the keyboard.
   procedure Poll is
   begin
      for E of Script (1 .. Script_Count) loop
         if E.Frame = Frame_Number then
            Yarlib.Core.Inject (Bedrock.Input.Key_Event (E.Key, E.Down));
         end if;
      end loop;
      if Settings_Overlay.Is_Open then
         Settings_Overlay.Poll;
         if not Settings_Overlay.Is_Open then
            Game_Controls.Flush;
            Save_Changes;
         end if;
      else
         Game_Controls.Poll;
      end if;
      Frame_Number := Frame_Number + 1;
   end Poll;

   -- Once per loop step: every Steps_Per_Tick-th step is a gameplay tick.
   procedure Update (Dt : Game.Frame_Loop.Frame_Duration) is
      pragma Unreferenced (Dt);
   begin
      if Settings_Overlay.Is_Open then
         return;
      end if;
      Step_Count := Step_Count + 1;
      if Step_Count = Steps_Per_Tick then
         Step_Count := 0;
         Game_Controls.Fill (Input);
         if Input.Interact_Pressed and then not Input.Left_Held and then not Input.Right_Held
           and then Game_World.Near_Settings
             (World.all, Player.X, Player.Y,
              Player.Y + Boolean'Pos (Sim.Physics.Vertical_Offset > 0))
         then
            Settings_Overlay.Open;
            Game_Controls.Flush;
            Step_Count := Steps_Per_Tick - 1;
            return;
         end if;
         declare
            Picked_Up : constant Natural :=
              Game_Simulation.Tick (Sim, World.all, Player, Input);
            pragma Unreferenced (Picked_Up);
         begin
            null;
         end;
         Game_Renderer.Snapshot (World.all, Player, Sim);
      end if;
   end Update;

   procedure Draw (Alpha : Game.Frame_Loop.Frame_Duration) is
      -- Alpha is the fraction of a loop step already elapsed; together with
      -- the steps since the last tick it says how far the next tick is.
      Alpha_Thousandths : constant Natural :=
        Natural (Integer'Integer_Value (Alpha) / 1000);
      Blend : constant Natural :=
        Natural'Min (1000, (Step_Count * 1000 + Alpha_Thousandths) / Steps_Per_Tick);
   begin
      Yarlib.Core.Begin_Drawing;
      if not Settings_Overlay.Is_Open then
         Last_Blend := Blend;
      end if;
      Game_Renderer.Draw (Last_Blend, Sim.Collected_Total);
      if Region_Messages.Opacity (Sim.Message) > 0 then
         declare
            Text : constant String := Region_Messages.Caption (Sim.Message);
            Alpha : constant Bedrock.Colors.Channel :=
              Bedrock.Colors.Channel (Region_Messages.Opacity (Sim.Message));
            X : constant Integer := (Window_Width - Text'Length * 18) / 2;
         begin
            Yarlib.Shapes.Draw_Rectangle (X - 12, Window_Height - 64, Text'Length * 18 + 24,
                                         41, (12, 20, 32, Alpha));
            Game_Text.Draw (Text, X, Window_Height - 54, 3, (255, 255, 255, Alpha));
         end;
      end if;
      if Settings_Overlay.Is_Open then
         Settings_Overlay.Draw (Game_World.Get_Settings (World.all).Shadow_Limit,
                                Shadow_Replay.Count (Sim.Replay));
      end if;
      Yarlib.Core.End_Drawing;
   end Draw;

   function Done return Boolean is
     (not Yarlib.Core.Window_Is_Open
      or else Yarlib.Core.Input_State (Yarlib.Core.Default.all).Quit_Requested
      or else Game_Controls.Quit_Requested
      or else (Frame_Limit > 0 and then Frame_Number >= Frame_Limit));

   Args_Ok : Boolean;
   At_Root : Boolean;
   Loaded  : Boolean;
   Failure : Ada.Strings.Unbounded.Unbounded_String;

begin
   Parse_Arguments (Args_Ok);
   if not Args_Ok then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;

   Game_Paths.Enter_Project_Root (At_Root);
   if not At_Root then
      Put_Line ("Cannot find the project folder (looked for " & Game_Paths.Root_Marker & ").");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;

   -- The same start-up order as the integration handoff: level, world,
   -- player, simulation; then the window and the renderer.
   Level_Data.Load (Ada.Strings.Unbounded.To_String (Level_File), Level, Loaded, Failure);
   if not Loaded then
      Put_Line ("Cannot load level: " & Ada.Strings.Unbounded.To_String (Failure));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;
   Game_Themes.Discover;
   if Frame_Limit = 0 then
      PAL_Preferences.Load (PAL_Preferences.Config_Directory);
   end if;
   Game_World.Initialize (World.all, Level);
   Player_Logic.Spawn (Player, World.all);
   Game_Simulation.Initialize (Sim, World.all, Player);

   Yarlib.Core.Init_Window (Window_Width, Window_Height, "Game Engine PAL");
   Game_Text.Initialize;
   Game_Renderer.Initialize (World.all, Player, Window_Width, Window_Height,
                             Sim.Physics.Vertical_Offset);

   declare
      use Input_Bindings;
      function Key_For (A : Action) return String is (Name (Get (A).Primary));
   begin
      Put_Line ("Move " & Key_For (Move_Left) & "/" & Key_For (Move_Right)
                & ", jump " & Key_For (Jump) & ", create shadow " & Key_For (Create_Shadow)
                & ", restart " & Key_For (Restart) & ", interact " & Key_For (Interact)
                & ", quit " & Key_For (Quit));
   end;
   if Frame_Limit > 0 then
      -- An automated run takes exactly one loop step per frame, so the same
      -- script gives the same result on any computer at any speed.
      while not Done loop
         Poll;
         Update (Game.Frame_Loop.Step_Dt);
         Draw (0.0);
      end loop;
   else
      Run_Loop;
   end if;

   if Ada.Strings.Unbounded.Length (Shot_File) > 0 then
      declare
         Saved : Boolean;
      begin
         Yarlib.PNG.Save (Yarlib.Core.Screenshot, Ada.Strings.Unbounded.To_String (Shot_File),
                          Saved);
         if not Saved then
            Put_Line ("Cannot write " & Ada.Strings.Unbounded.To_String (Shot_File));
         end if;
      end;
   end if;
   if Settings_Overlay.Is_Open then
      Save_Changes;
   end if;
   Yarlib.Core.Close_Window;

   declare
      Seconds : constant Float :=
        Float (Ada.Real_Time.To_Duration (Ada.Real_Time."-" (Ada.Real_Time.Clock, Started)));
   begin
      Put_Line ("frames" & Natural'Image (Frame_Number) & " in" & Integer'Image (Integer (Seconds))
                & " s");
   end;
   Put_Line ("ticks" & Natural'Image (Sim.Tick_Count) & ", collected"
             & Natural'Image (Sim.Collected_Total) & ", player at ("
             & Image (Natural (Player.X)) & "," & Image (Natural (Player.Y)) & "), sprites loaded"
             & Natural'Image (Sprite_Textures.Loaded_Count) & ", failed"
             & Natural'Image (Sprite_Textures.Failed_Count) & ", midpoint y"
             & Integer'Image (Game_Renderer.Player_Pixel_Y (500)) & ", shadows" & Natural'Image (Shadow_Replay.Count (Sim.Replay))
             & ", clip " & Game_Renderer.Animation_Status
             & ", settings " & Settings_Overlay.Status & ", caption "
             & Region_Messages.Caption (Sim.Message) & " alpha" & Region_Messages.Opacity (Sim.Message)'Image);
exception
   when E : Constraint_Error | Program_Error =>
      Put_Line ("Game Engine PAL stopped: " & Ada.Exceptions.Exception_Message (E));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
end Window_Demo;
