
with Ada.Text_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Exceptions;

package body Level_Data is

   use Ada.Strings.Unbounded;

   type Config_Section is (Switches, Doors, Settings, Messages);
   type Setting_Key is (Walk_Ticks_Per_Cell, Water_Walk_Ticks_Per_Cell, Shadow_Limit);
   type Setting_Flags is array (Setting_Key) of Boolean;
   procedure Parse_Entry
     (Level : in out Level_Map; Section : Config_Section;
      Line : String; Line_No : Positive; Seen_Settings : in out Setting_Flags) is separate;

   function Get_Settings (Level : Level_Map) return Gameplay_Settings is
     (Level.Settings);

   function Region_At (Level : Level_Map; X, Top, Bottom : Integer) return Natural is
   begin
      for I in reverse Level.Regions.First_Index .. Level.Regions.Last_Index loop
         declare
            R : Message_Region renames Level.Regions (I);
         begin
            if X in R.X1 .. R.X2 and then Top <= R.Y2 and then Bottom >= R.Y1 then
               return I;
            end if;
         end;
      end loop;
      return 0;
   end Region_At;

   function Message (Level : Level_Map; Id : Positive) return Message_Region is
     (Level.Regions (Id));

   function Switch_At (Level : Level_Map; X, Y : Positive) return Switch_Config is
   begin
      for Item of Level.Switches loop
         if Item.X = X and then Item.Y = Y then
            return Item;
         end if;
      end loop;
      return (X => X, Y => Y, others => <>);
   end Switch_At;

   function Door_At (Level : Level_Map; X, Y : Positive) return Door_Config is
   begin
      for Item of Level.Doors loop
         if Item.X = X and then Item.Y = Y then
            return Item;
         end if;
      end loop;
      return (X => X, Y => Y, others => <>);
   end Door_At;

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
         Reading_Legend, Reading_Config, Complete);

      File    : File_Type;
      Opened  : Boolean := False;
      State   : Section_State := Expect_Map;
      Spawns  : Natural := 0;
      Line_No : Natural := 0;
      Has_Map_Content : Boolean := False;
      Section : Config_Section := Switches;
      Seen : array (Config_Section) of Boolean := [others => False];
      Seen_Settings : Setting_Flags := [others => False];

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
         if Line'Length > Max_Width then
            Fail ("Map exceeds maximum width");
         end if;

         if Level.Map_Height >= Max_Height then
            Fail ("Map exceeds maximum height");
         end if;

         -- The grid starts filled with spaces, including the unwritten
         -- suffix of each row. A blank line still consumes one row.
         Level.Map_Width := Natural'Max (Level.Map_Width, Line'Length);
         Level.Map_Height := Level.Map_Height + 1;

         for X in Line'Range loop
            Level.Grid (Level.Map_Height, X) := Line (X);
            Has_Map_Content := Has_Map_Content or else Line (X) /= ' ';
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
                     if not Has_Map_Content then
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
                  declare
                     Header : constant String := Trim (Line, Ada.Strings.Both);
                  begin
                     if Header /= "" then
                        for Kind in Config_Section loop
                           if Header = "[" & Kind'Image & "]" then
                              if Seen (Kind) then
                                 Fail ("Duplicate section " & Header);
                              end if;
                              Section := Kind;
                              Seen (Kind) := True;
                              State := Reading_Config;
                              exit;
                           end if;
                        end loop;
                        if State = Complete then
                           Fail ("Unexpected configuration section: " & Header);
                        end if;
                     end if;
                  end;

               when Reading_Config =>
                  if Trim (Line, Ada.Strings.Both) = "[/" & Section'Image & "]" then
                     State := Complete;
                  elsif Trim (Line, Ada.Strings.Both) /= "" then
                     begin
                        Parse_Entry (Level, Section, Line, Line_No, Seen_Settings);
                     exception
                        when E : Constraint_Error =>
                           Fail (Ada.Exceptions.Exception_Message (E));
                     end;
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

      -- Resolve forward references only after all sections have been read.
      for Door of Level.Doors loop
         for Id of Door.Inputs loop
            if not (for some Item of Level.Switches => Item.Id = Id) then
               Line_No := Door.Source_Line;
               Fail ("Unknown switch ID" & Id'Image);
            end if;
         end loop;
      end loop;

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
