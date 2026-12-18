with Ada.Containers.Indefinite_Vectors;
with Ada.Directories;
with Sprite_Assets;

package body Game_Themes is
   package Names is new Ada.Containers.Indefinite_Vectors (Positive, String);
   package Sorting is new Names.Generic_Sorting;
   Additional : Names.Vector;
   Index : Natural := 0;

   procedure Discover (Root : String := Theme_Root) is
      use Ada.Directories;
      Search : Search_Type;
      Item : Directory_Entry_Type;
   begin
      Additional.Clear;
      Index := 0;
      if not Exists (Root) or else Kind (Root) /= Directory then
         return;
      end if;
      Start_Search (Search, Root, "*", [Directory => True, others => False]);
      while More_Entries (Search) loop
         Get_Next_Entry (Search, Item);
         declare
            Name : constant String := Simple_Name (Item);
         begin
            if Name /= "default" and then Sprite_Assets.Is_Valid_Sprite_Key (Name) then
               Additional.Append (Name);
            end if;
         end;
      end loop;
      End_Search (Search);
      Sorting.Sort (Additional);
   exception
      when Name_Error | Use_Error => Additional.Clear;
   end Discover;

   function Current return String is
     (if Index = 0 then "default" else Additional.Element (Index));
   function Count return Positive is (1 + Natural (Additional.Length));

   procedure Choose (Name : String) is
   begin
      Index := Additional.Find_Index (Name);
   end Choose;

   procedure Cycle (Direction : Integer) is
   begin
      Index := (Index + Direction) mod Count;
   end Cycle;
end Game_Themes;
