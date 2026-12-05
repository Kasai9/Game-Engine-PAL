
with Ada.Strings.Unbounded;
with Prefab_Registry;

-- Defines the structure used to load and access game levels.
-- Each level stores an ASCII map and references objects
-- defined in the shared prefab registry.
package Level_Data is

   Max_Width  : constant Positive := 128;
   Max_Height : constant Positive := 64;

   -- Stores a level's map dimensions, symbols, and prefab mappings.
   type Level_Map is private;

   -- Reads a level file and validates its map and legend.
   -- Success is False when the file is missing or invalid.
   -- Error contains a description when loading fails.
   procedure Load
     (File_Name : String;
      Level     : out Level_Map;
      Success   : out Boolean;
      Error     : out Ada.Strings.Unbounded.Unbounded_String);

   -- Returns the dimensions of the loaded map.
   function Width (Level : Level_Map) return Natural;
   function Height (Level : Level_Map) return Natural;

   -- Returns the ASCII symbol stored at a map position.
   -- Coordinates begin at column 1, row 1.
   function Symbol_At
     (Level : Level_Map;
      X, Y  : Positive) return Character;

   -- Resolves the object at a map position using the legend.
   function Prefab_At
     (Level : Level_Map;
      X, Y  : Positive) return Prefab_Registry.Object_Type;

private

   -- Stores the ASCII characters that make up the level.
   type Map_Grid is
     array (Positive range 1 .. Max_Height,
            Positive range 1 .. Max_Width) of Character;

   -- Maps ASCII characters to predefined object types.
   type Prefab_Lookup is
     array (Character) of Prefab_Registry.Object_Type;

   -- Tracks which characters are explicitly defined in the legend.
   type Legend_Flags is array (Character) of Boolean;

   type Level_Map is record
      Map_Width  : Natural := 0;
      Map_Height : Natural := 0;

      Grid : Map_Grid := (others => (others => ' '));

      Legend : Prefab_Lookup :=
        (others => Prefab_Registry.Empty);

      Defined : Legend_Flags := (others => False);
   end record;

end Level_Data;
