
with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Prefab_Registry;

-- Tests level loading, map access, prefab lookup, and error handling.
procedure Test_Level_Data is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use Level_Data;
   use Prefab_Registry;

   Level   : Level_Map;
   Success : Boolean;
   Error   : Unbounded_String;
   Fails   : Natural := 0;

   -- Records whether an individual test passed.
   procedure Check (Name : String; Condition : Boolean) is
   begin
      if Condition then
         Put_Line ("PASS  " & Name);
      else
         Put_Line ("FAIL  " & Name);
         Fails := Fails + 1;
      end if;
   end Check;

   Fixtures : constant String := "tests/game/fixtures/";

   procedure Check_Invalid (Name, Diagnostic : String) is
   begin
      Load (Fixtures & Name & ".txt", Level, Success, Error);
      Check (Name & " reports the expected error",
             not Success and then Index (Error, "Line ") = 1
             and then Index (Error, Diagnostic) > 0);
      Check (Name & " clears the map",
             Width (Level) = 0 and then Height (Level) = 0);
   end Check_Invalid;

begin
   Put_Line ("LEVEL LOADER TESTS");
   New_Line;

   -- Keep the original rectangular map as a compatibility fixture.
   Load (Fixtures & "reference_menu.txt", Level, Success, Error);

   Check ("Menu level loads successfully", Success);

   if not Success then
      Put_Line ("Loader error: " & To_String (Error));
      raise Program_Error with "Menu level failed to load";
   end if;

   -- Verify map dimensions.
   Check ("Map width is 20", Width (Level) = 20);
   Check ("Map height is 6", Height (Level) = 6);

   -- Verify stored map characters.
   Check ("Wall symbol is #", Symbol_At (Level, 1, 1) = '#');
   Check ("Player spawn symbol is S", Symbol_At (Level, 3, 5) = 'S');
   Check ("Empty space is preserved", Symbol_At (Level, 2, 2) = ' ');
   Check ("Ground symbol is =", Symbol_At (Level, 1, 6) = '=');

   -- Verify that legend characters resolve to the correct prefabs.
   Check ("Wall resolves to BRICK_WALL",
          Prefab_At (Level, 1, 1) = Brick_Wall);

   Check ("Player spawn resolves to PLAYER_SPAWN",
          Prefab_At (Level, 3, 5) = Player_Spawn);

   Check ("Key resolves to KEY_ITEM",
          Prefab_At (Level, 9, 3) = Key_Item);

   Check ("Crate resolves to WOODEN_CRATE",
          Prefab_At (Level, 11, 5) = Wooden_Crate);

   Check ("Start door resolves to START_DOOR",
          Prefab_At (Level, 16, 5) = Start_Door);

   Check ("Exit door resolves to EXIT_DOOR",
          Prefab_At (Level, 18, 5) = Exit_Door);

   Check ("Ground resolves to GROUND",
          Prefab_At (Level, 1, 6) = Ground);

   Check ("Empty cells resolve to EMPTY",
          Prefab_At (Level, 2, 2) = Empty);

   Load (Fixtures & "ragged.txt", Level, Success, Error);
   Check ("Ragged map loads", Success);
   if Success then
      Check ("Later longest row includes its two trailing spaces",
             Width (Level) = 7);
      Check ("Leading, internal and final blank rows all count",
             Height (Level) = 6);
      Check ("Spawn retains its indentation",
             Symbol_At (Level, 1, 2) = ' '
             and then Prefab_At (Level, 3, 2) = Player_Spawn);
      Check ("Explicit spaces preserve the wall positions",
             Symbol_At (Level, 2, 4) = '#'
             and then Symbol_At (Level, 3, 4) = ' '
             and then Symbol_At (Level, 5, 4) = '#');
      Check ("Short and blank rows have empty cells to the right",
             Prefab_At (Level, 7, 2) = Empty
             and then Prefab_At (Level, 7, 3) = Empty
             and then Prefab_At (Level, 7, 6) = Empty);
   end if;

   Load (Fixtures & "maximum.txt", Level, Success, Error);
   Check ("Maximum dimensions and bottom-right cell are supported",
          Success and then Width (Level) = Max_Width
          and then Height (Level) = Max_Height
          and then Prefab_At (Level, Max_Width, Max_Height) = Brick_Wall);

   Check_Invalid ("too_wide", "Map exceeds maximum width");
   Check_Invalid ("too_tall", "Map exceeds maximum height");
   Check_Invalid ("empty", "Map cannot be empty");
   Check_Invalid ("undefined_symbol", "Undefined map symbol: """);
   Check_Invalid ("no_spawn", "exactly one player spawn");
   Check_Invalid ("multiple_spawns", "exactly one player spawn");
   Check_Invalid ("missing_switch", "Unknown switch ID");
   Check_Invalid ("duplicate_switch", "Duplicate switch ID");
   Check_Invalid ("duplicate_door", "Duplicate door ID");
   Check_Invalid ("wrong_cell", "Expected SWITCH");
   Check_Invalid ("outside_map", "outside map");
   Check_Invalid ("missing_id", "Expected decimal integer");
   Check_Invalid ("zero_cadence", "at least 1");
   Check_Invalid ("negative_setting", "Expected decimal integer");
   Check_Invalid ("unknown_setting", "Unsupported setting");
   Check_Invalid ("duplicate_setting", "Duplicate setting");
   Check_Invalid ("bad_setting", "Unexpected text");

   Load (Fixtures & "settings_partial.txt", Level, Success, Error);
   Check ("Omitted settings keep their individual defaults",
          Success and then Get_Settings (Level) = (1, 2, 1));

   -- Verify that missing files are rejected safely.
   Load ("game/levels/missing_level.txt", Level, Success, Error);

   Check ("Missing file is rejected", not Success);
   Check ("Missing file reports an error",
          Length (Error) > 0);

   Check ("Failed load clears map dimensions",
          Width (Level) = 0 and then Height (Level) = 0);

   New_Line;

   if Fails = 0 then
      Put_Line ("ALL LEVEL LOADER TESTS PASSED");
   else
      Put_Line ("FAILED TESTS:" & Natural'Image (Fails));
      raise Program_Error with "Level loader tests failed";
   end if;

end Test_Level_Data;
