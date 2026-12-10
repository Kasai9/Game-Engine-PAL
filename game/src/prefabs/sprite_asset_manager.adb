with Ada.Directories;
with Ada.Strings.Unbounded;

with Sprite_Assets;
with Sprite_Placeholder;

package body Sprite_Asset_Manager is

   use Ada.Strings.Unbounded;
   use type Ada.Directories.File_Kind;

   procedure Resolve
     (Sprite_Key : String;
      Path       : out Unbounded_String;
      Ready      : out Boolean;
      Created    : out Boolean)
   is
      Generated : Boolean := False;
   begin
      Path := Null_Unbounded_String;
      Ready := False;
      Created := False;

      -- Reject invalid identifiers before filesystem access.
      if not Sprite_Assets.Is_Valid_Sprite_Key (Sprite_Key) then
         return;
      end if;

      declare
         File_Path : constant String :=
           Sprite_Assets.Sprite_Path (Sprite_Key);
      begin
         Path := To_Unbounded_String (File_Path);

         -- Preserve existing files without modifying them.
         if Ada.Directories.Exists (File_Path) then
            Ready :=
              Ada.Directories.Kind (File_Path) =
                Ada.Directories.Ordinary_File;
            return;
         end if;

         -- Generate the missing PNG through the existing
         -- dedicated placeholder package.
         Sprite_Placeholder.Create_Missing_Sprite
           (Sprite_Key, Generated);

         -- Confirm that the resolved path is now a file.
         if Ada.Directories.Exists (File_Path) then
            Ready :=
              Ada.Directories.Kind (File_Path) =
                Ada.Directories.Ordinary_File;
         end if;

         Created := Generated and then Ready;
      end;

   exception
      when others =>
         Ready := False;
         Created := False;
   end Resolve;

end Sprite_Asset_Manager;
