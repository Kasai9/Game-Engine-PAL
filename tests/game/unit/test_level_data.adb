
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

begin
   Put_Line ("LEVEL LOADER TESTS");
   New_Line;

   -- Load the main menu level.
   Load ("game/levels/menu.txt", Level, Success, Error);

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
