package PAL_Preferences is
   function Config_Directory return String;
   procedure Load (Directory : String);
   function Save (Directory : String) return Boolean;
end PAL_Preferences;
