-- Finds the repository root so the game can be started from any folder.
--
-- Level and sprite paths in this project are relative to the repository
-- root (for example game/levels/menu.txt and game/assets/sprites/). A
-- program launched from game/bin, from game/, or from a shortcut would
-- otherwise fail to find them.
package Game_Paths is

   -- The file that marks the repository root, relative to it.
   Root_Marker : constant String := "game/levels/menu.txt";

   -- Looks for Root_Marker in the current folder and then in up to five
   -- parent folders, and makes the folder that contains it the current
   -- folder. Found is False, and the current folder is unchanged, when no
   -- such folder exists.
   procedure Enter_Project_Root (Found : out Boolean);

end Game_Paths;
