package body Sprite_Assets is

   function Is_Valid_Sprite_Key
     (Key : String) return Boolean
   is
   begin
      if Key'Length = 0 or else Key'Length > 32 then
         return False;
      end if;

      if Key (Key'First) not in 'a' .. 'z' then
         return False;
      end if;

      for C of Key loop
         if C not in 'a' .. 'z'
           and then C not in '0' .. '9'
           and then C /= '_'
         then
            return False;
         end if;
      end loop;

      return True;
   end Is_Valid_Sprite_Key;

   function Sprite_Path
     (Key : String) return String
   is
   begin
      if not Is_Valid_Sprite_Key (Key) then
         raise Constraint_Error with
           "Invalid sprite key: " & Key;
      end if;

      return Sprite_Directory & "/" & Key & ".png";
   end Sprite_Path;

end Sprite_Assets;
