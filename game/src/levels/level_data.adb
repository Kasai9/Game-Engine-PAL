
with Ada.Text_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Exceptions;

package body Level_Data is

   use Ada.Strings.Unbounded;

   -- Returns the number of columns in the loaded level.
   function Width (Level : Level_Map) return Natural is
   begin
      return Level.Map_Width;
   end Width;

   -- Returns the number of rows in the loaded level.
   function Height (Level : Level_Map) return Natural is
   begin
      return Level.Map_Height;
   end Height;

   -- Retrieves a map character using one-based coordinates.
   function Symbol_At
     (Level : Level_Map;
      X, Y  : Positive) return Character
   is
   begin
      if X > Level.Map_Width or else Y > Level.Map_Height then
         raise Constraint_Error with "Map position is outside the level";
      end if;

      return Level.Grid (Y, X);
   end Symbol_At;

   -- Resolves a map character to its predefined object type.
   function Prefab_At
     (Level : Level_Map;
      X, Y  : Positive) return Prefab_Registry.Object_Type
   is
      Symbol : constant Character := Symbol_At (Level, X, Y);
   begin
      return Level.Legend (Symbol);
   end Prefab_At;

   -- Reads and validates a complete ASCII level file.
   procedure Load
     (File_Name : String;
      Level     : out Level_Map;
      Success   : out Boolean;
      Error     : out Unbounded_String)
   is
      use Ada.Text_IO;
      use Ada.Strings.Fixed;
      use Prefab_Registry;

      type Section_State is
        (Expect_Map, Reading_Map, Expect_Legend,
         Reading_Legend, Complete);

      File    : File_Type;
      Opened  : Boolean := False;
      State   : Section_State := Expect_Map;
      Spawns  : Natural := 0;
      Line_No : Natural := 0;

      Invalid_Level : exception;

      -- Reports an invalid level and stops parsing.
      procedure Fail (Message : String) is
      begin
         Error := To_Unbounded_String
           ("Line" & Natural'Image (Line_No) & ": " & Message);
         raise Invalid_Level;
      end Fail;

      -- Stores one complete row without removing spaces.
      procedure Read_Map_Row (Line : String) is
      begin
         if Line'Length = 0 then
            Fail ("Empty map rows are not allowed");
         end if;

         if Line'Length > Max_Width then
            Fail ("Map exceeds maximum width");
         end if;

         if Level.Map_Height >= Max_Height then
            Fail ("Map exceeds maximum height");
         end if;

         if Level.Map_Width = 0 then
            Level.Map_Width := Line'Length;
         elsif Line'Length /= Level.Map_Width then
            Fail ("All map rows must have the same width");
         end if;

         Level.Map_Height := Level.Map_Height + 1;

         for X in Line'Range loop
            Level.Grid (Level.Map_Height, X) := Line (X);
         end loop;
      end Read_Map_Row;

      -- Associates one ASCII character with a registered prefab.
      procedure Read_Legend_Entry (Line : String) is
         Symbol : Character;
         Kind   : Object_Type;
      begin
         -- Entries follow the format: # = BRICK_WALL
         if Line'Length < 5 then
            Fail ("Invalid legend entry");
         end if;

         if Line (2) /= ' ' or else
            Line (3) /= '=' or else
            Line (4) /= ' '
         then
            Fail ("Legend format must be: SYMBOL = PREFAB_NAME");
         end if;

         Symbol := Line (1);

         if Symbol = ' ' then
            Fail ("Space is reserved for empty cells");
         end if;

         if Level.Defined (Symbol) then
            Fail ("Duplicate legend symbol: " & Symbol);
         end if;

         declare
            Name : constant String :=
              Trim (Line (5 .. Line'Last), Ada.Strings.Both);
         begin
            if Name'Length = 0 then
               Fail ("Prefab name cannot be empty");
            end if;

            begin
               Kind := From_Name (Name);
            exception
               when Constraint_Error =>
                  Fail ("Unknown prefab name: " & Name);
            end;
         end;

         Level.Legend (Symbol) := Kind;
         Level.Defined (Symbol) := True;
      end Read_Legend_Entry;

   begin
      -- Initialize the level before attempting to load a file.
      Level := (others => <>);
      Success := False;
      Error := Null_Unbounded_String;

      Open (File, In_File, File_Name);
      Opened := True;

      while not End_Of_File (File) loop
         declare
            Line : constant String := Get_Line (File);
         begin
            Line_No := Line_No + 1;

            case State is

               when Expect_Map =>
                  if Trim (Line, Ada.Strings.Both) = "[MAP]" then
                     State := Reading_Map;
                  elsif Trim (Line, Ada.Strings.Both) /= "" then
                     Fail ("Expected [MAP] section");
                  end if;

               when Reading_Map =>
                  if Line = "[/MAP]" then
                     if Level.Map_Height = 0 then
                        Fail ("Map cannot be empty");
                     end if;

                     State := Expect_Legend;
                  else
                     Read_Map_Row (Line);
                  end if;

               when Expect_Legend =>
                  if Trim (Line, Ada.Strings.Both) = "[LEGEND]" then
                     State := Reading_Legend;
                  elsif Trim (Line, Ada.Strings.Both) /= "" then
                     Fail ("Expected [LEGEND] section");
                  end if;

               when Reading_Legend =>
                  if Trim (Line, Ada.Strings.Both) = "[/LEGEND]" then
                     State := Complete;
                  elsif Trim (Line, Ada.Strings.Both) /= "" then
                     Read_Legend_Entry (Line);
                  end if;

               when Complete =>
                  if Trim (Line, Ada.Strings.Both) /= "" then
                     Fail ("Unexpected content after [/LEGEND]");
                  end if;

            end case;
         end;
      end loop;

      Close (File);
      Opened := False;

      if State /= Complete then
         Fail ("Level file is missing a required section");
      end if;

      -- Validate every symbol against the completed legend.
      for Y in 1 .. Level.Map_Height loop
         for X in 1 .. Level.Map_Width loop
            declare
               Symbol : constant Character := Level.Grid (Y, X);
            begin
               if Symbol /= ' ' then
                  if not Level.Defined (Symbol) then
                     Fail ("Undefined map symbol: " & Symbol);
                  end if;

                  if Level.Legend (Symbol) = Player_Spawn then
                     Spawns := Spawns + 1;
                  end if;
               end if;
            end;
         end loop;
      end loop;

      if Spawns /= 1 then
         Fail ("Level must contain exactly one player spawn");
      end if;

      Success := True;

   exception
      when Invalid_Level =>
         if Opened then
            Close (File);
         end if;

         Success := False;
         Level := (others => <>);

      when E : others =>
         if Opened then
            Close (File);
         end if;

         Success := False;
         Level := (others => <>);

         Error := To_Unbounded_String
           ("Unable to load level: " &
            Ada.Exceptions.Exception_Message (E));
   end Load;

end Level_Data;
