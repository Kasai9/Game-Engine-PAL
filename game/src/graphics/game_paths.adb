with Ada.Directories;

package body Game_Paths is

   procedure Enter_Project_Root (Found : out Boolean) is
      Start : constant String := Ada.Directories.Current_Directory;
   begin
      Found := False;
      for Level in 0 .. 5 loop
         if Ada.Directories.Exists (Root_Marker) then
            Found := True;
            return;
         end if;
         Ada.Directories.Set_Directory ("..");
      end loop;
      Ada.Directories.Set_Directory (Start);
   exception
      when others =>
         Ada.Directories.Set_Directory (Start);
         Found := False;
   end Enter_Project_Root;

end Game_Paths;
