
with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Player_Logic;
with Prefab_Registry;

-- Displays a loaded level and tests player movement in the terminal.
procedure Menu_Demo is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Prefab_Registry.Object_Type;

   Level   : Level_Data.Level_Map;
   Player  : Player_Logic.Player_State;
   Success : Boolean;
   Error   : Unbounded_String;
   Command : Character;
   Spawn_Found : Boolean := False;

   -- Finds the player spawn defined in the level map.
   procedure Find_Spawn is
   begin
      for Y in 1 .. Level_Data.Height (Level) loop
         for X in 1 .. Level_Data.Width (Level) loop
            if Level_Data.Prefab_At (Level, X, Y) =
               Prefab_Registry.Player_Spawn
            then
               Player.X := X;
               Player.Y := Y;
               Spawn_Found := True;
               return;
            end if;
         end loop;
      end loop;
   end Find_Spawn;

   -- Draws the map with the player's current position.
   -- The original map remains unchanged during movement.
   procedure Draw is
   begin
      New_Line;
      Put_Line ("GAME ENGINE PAL - MAIN MENU");
      Put_Line ("---------------------------");

      for Y in 1 .. Level_Data.Height (Level) loop
         for X in 1 .. Level_Data.Width (Level) loop
            if X = Player.X and then Y = Player.Y then
               Put ('P');
            else
               Put (Level_Data.Symbol_At (Level, X, Y));
            end if;
         end loop;

         New_Line;
      end loop;

      New_Line;
      Put_Line
        ("Player Position: (" &
         Integer'Image (Player.X) & "," &
         Integer'Image (Player.Y) & " )");

      Put_Line ("A = Left | D = Right | Q = Quit");
      Put_Line ("Walls and solid objects block movement.");
      Put_Line ("Doors and item interactions are not implemented yet.");
   end Draw;

begin
   -- Load the menu from its external level file.
   Level_Data.Load
     ("game/levels/menu.txt", Level, Success, Error);

   if not Success then
      Put_Line ("Failed to load level: " & To_String (Error));
      return;
   end if;

   Find_Spawn;

   if not Spawn_Found then
      Put_Line ("Level does not contain a player spawn.");
      return;
   end if;

   -- Read one movement command per turn.
   loop
      Draw;

      Put ("Command: ");
      Get (Command);
      Skip_Line;

      case Command is
         when 'a' | 'A' =>
            Player_Logic.Move (Player, -1, Level);

         when 'd' | 'D' =>
            Player_Logic.Move (Player, 1, Level);

         when 'q' | 'Q' =>
            exit;

         when others =>
            Put_Line ("Invalid command.");
      end case;
   end loop;

   Put_Line ("Menu demo ended.");

end Menu_Demo;
