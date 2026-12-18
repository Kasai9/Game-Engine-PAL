with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with Bedrock.Input;
with Game_Themes;
with GNAT.OS_Lib;
with Input_Bindings; use Input_Bindings;

package body PAL_Preferences is
   function Config_Directory return String is
      use Ada.Environment_Variables;
      function Absolute (Path : String) return Boolean is
        (Path'Length > 0 and then GNAT.OS_Lib.Is_Absolute_Path (Path));
      Appdata : constant String := Value ("APPDATA", "");
      Xdg : constant String := Value ("XDG_CONFIG_HOME", "");
      User_Home : constant String := Value ("HOME", "");
   begin
      if Absolute (Appdata) then
         return Appdata & "/GameEnginePAL";
      elsif Absolute (Xdg) then
         return Xdg & "/GameEnginePAL";
      elsif Absolute (User_Home) then
         return User_Home & "/.config/GameEnginePAL";
      end if;
      return "";
   end Config_Directory;

   procedure Load (Directory : String) is
      File : File_Type;
      Candidate : Binding_Table := Defaults;
      Theme : Unbounded_String;
   begin
      if Directory = "" then
         return;
      end if;
      if Ada.Directories.Exists (Directory & "/controls.cfg") then
         Open (File, In_File, Directory & "/controls.cfg");
      elsif Ada.Directories.Exists (Directory & "/controls.prev") then
         Open (File, In_File, Directory & "/controls.prev");
      else
         return;
      end if;
      if Get_Line (File) = "PAL1" then
         Theme := To_Unbounded_String (Get_Line (File));
         for A in Action loop
            Candidate (A).Primary := Bedrock.Input.Key'Value (Get_Line (File));
         end loop;
         if Install (Candidate) then
            Game_Themes.Choose (To_String (Theme));
         end if;
      end if;
      Close (File);
   exception
      when End_Error | Name_Error | Use_Error | Device_Error | Constraint_Error =>
         if Is_Open (File) then
            Close (File);
         end if;
   end Load;

   function Save (Directory : String) return Boolean is
      File : File_Type;
      OK : Boolean;
      Target : constant String := Directory & "/controls.cfg";
      Backup : constant String := Directory & "/controls.prev";
      Staging : constant String := Directory & "/controls.tmp" &
        Integer'Image (GNAT.OS_Lib.Pid_To_Integer (GNAT.OS_Lib.Current_Process_Id));
   begin
      if Directory = "" then
         return False;
      end if;
      Ada.Directories.Create_Path (Directory);
      Create (File, Out_File, Staging);
      Put_Line (File, "PAL1");
      Put_Line (File, Game_Themes.Current);
      for A in Action loop
         Put_Line (File, Get (A).Primary'Image);
      end loop;
      Close (File);
      -- Windows rename requires an unused destination. Keep a readable
      -- previous version across the two renames, including after a crash.
      if Ada.Directories.Exists (Target) then
         if Ada.Directories.Exists (Backup) then
            Ada.Directories.Delete_File (Backup);
         end if;
         Ada.Directories.Rename (Target, Backup);
      end if;
      GNAT.OS_Lib.Rename_File (Staging, Target, OK);
      if OK and then Ada.Directories.Exists (Backup) then
         Ada.Directories.Delete_File (Backup);
      end if;
      return OK;
   exception
      when Name_Error | Use_Error | Device_Error =>
         if Is_Open (File) then
            Close (File);
         end if;
         return False;
   end Save;
end PAL_Preferences;
