
with Ada.Strings.Unbounded;
with Ada.Containers.Vectors;
with Prefab_Registry;

-- Defines the structure used to load and access game levels.
-- Each level stores an ASCII map and references objects
-- defined in the shared prefab registry.
package Level_Data is

   Max_Width  : constant Positive := 128;
   Max_Height : constant Positive := 64;

   -- Stores a level's map dimensions, symbols, and prefab mappings.
   type Level_Map is private;

   Default_Walk_Ticks : constant Positive := 1;
   Default_Water_Walk_Ticks : constant Positive := 2;
   type Gameplay_Settings is record
      Walk_Ticks_Per_Cell       : Positive := Default_Walk_Ticks;
      Water_Walk_Ticks_Per_Cell : Positive := Default_Water_Walk_Ticks;
      Shadow_Limit              : Natural := 2;
   end record;
   function Get_Settings (Level : Level_Map) return Gameplay_Settings;

   subtype Fade_Duration is Natural range 0 .. 120;
   type Message_Region is record
      X1, Y1, X2, Y2 : Positive;
      Fade : Fade_Duration;
      Text : Ada.Strings.Unbounded.Unbounded_String;
   end record;
   function Region_At (Level : Level_Map; X, Top, Bottom : Integer) return Natural;
   function Message (Level : Level_Map; Id : Positive) return Message_Region;

   type Switch_Mode is (Toggle, Hold, Once);
   type Door_Condition is (All_On, Any_On, None_On);
   package Id_Lists is new Ada.Containers.Vectors (Positive, Positive);

   -- ID zero identifies a map object with no configuration entry.
   type Switch_Config is record
      Id : Natural := 0;
      X, Y : Positive := 1;
      Mode : Switch_Mode := Toggle;
      Initially_On : Boolean := False;
   end record;

   type Door_Config is record
      Id : Natural := 0;
      X, Y : Positive := 1;
      Condition : Door_Condition := Any_On;
      Inputs : Id_Lists.Vector;
      Source_Line : Natural := 0;
   end record;

   function Switch_At (Level : Level_Map; X, Y : Positive) return Switch_Config;
   function Door_At (Level : Level_Map; X, Y : Positive) return Door_Config;

   -- Reads a level file and validates its map and legend.
   -- Success is False when the file is missing or invalid.
   -- Error contains a description when loading fails.
   procedure Load
     (File_Name : String;
      Level     : out Level_Map;
      Success   : out Boolean;
      Error     : out Ada.Strings.Unbounded.Unbounded_String);

   -- Width counts the longest untrimmed row. Height includes blank rows.
   function Width (Level : Level_Map) return Natural;
   function Height (Level : Level_Map) return Natural;

   -- Returns the ASCII symbol stored at a map position.
   -- Coordinates begin at column 1, row 1. Short rows end in empty spaces.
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

   package Switch_Lists is new Ada.Containers.Vectors (Positive, Switch_Config);
   package Door_Lists is new Ada.Containers.Vectors (Positive, Door_Config);
   package Region_Lists is new Ada.Containers.Vectors (Positive, Message_Region);

   type Level_Map is record
      Map_Width  : Natural := 0;
      Map_Height : Natural := 0;

      Grid : Map_Grid := (others => (others => ' '));

      Legend : Prefab_Lookup :=
        (others => Prefab_Registry.Empty);

      Defined : Legend_Flags := (others => False);
      Switches : Switch_Lists.Vector;
      Doors    : Door_Lists.Vector;
      Regions  : Region_Lists.Vector;
      Settings : Gameplay_Settings;
   end record;

end Level_Data;
