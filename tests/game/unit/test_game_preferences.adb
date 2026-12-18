with Ada.Calendar;
with Ada.Directories; use Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Text_IO; use Ada.Text_IO;
with Bedrock.Input; use Bedrock.Input;
with Game_Themes;
with Input_Bindings; use Input_Bindings;
with PAL_Preferences;

procedure Test_Game_Preferences is
   Temp : constant String := Ada.Environment_Variables.Value
     ("TEMP", Ada.Environment_Variables.Value ("TMPDIR", "/tmp"));
   Stamp : constant String := Ada.Strings.Fixed.Trim
     (Duration'Image (Ada.Calendar.Seconds (Ada.Calendar.Clock)), Ada.Strings.Both);
   Dir : constant String := Compose (Temp, "pal-prefs-" & Stamp);
   File : File_Type;
begin
   Create_Directory (Dir);
   Create_Directory (Compose (Dir, "winter"));
   Create_Directory (Compose (Dir, "bad-name"));
   Game_Themes.Discover (Dir);
   pragma Assert (Game_Themes.Count = 2 and then Game_Themes.Current = "default");
   Game_Themes.Cycle (-1);
   pragma Assert (Game_Themes.Current = "winter");
   pragma Assert (not Rebind (Jump, Key_Right));
   pragma Assert (Rebind (Jump, Key_J));
   pragma Assert (PAL_Preferences.Save (Dir));
   pragma Assert (Rebind (Jump, Key_K));
   pragma Assert (PAL_Preferences.Save (Dir));
   pragma Assert (Install (Defaults));
   Game_Themes.Cycle (1);
   PAL_Preferences.Load (Dir);
   pragma Assert (Get (Jump).Primary = Key_K and then Game_Themes.Current = "winter");
   Create (File, Out_File, Compose (Dir, "controls.cfg"));
   Put_Line (File, "PAL1");
   Put_Line (File, "winter");
   Put_Line (File, "INVALID_KEY");
   Close (File);
   PAL_Preferences.Load (Dir);
   pragma Assert (Get (Jump).Primary = Key_K);
   pragma Assert (Install (Defaults));
   Delete_File (Compose (Dir, "controls.cfg"));
   Delete_Directory (Compose (Dir, "winter"));
   Delete_Directory (Compose (Dir, "bad-name"));
   Delete_Directory (Dir);
   Game_Themes.Discover;
   Put_Line ("PASS  theme discovery, binding conflicts and preference save/reload");
end Test_Game_Preferences;
