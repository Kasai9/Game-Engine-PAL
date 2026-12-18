
-- Defines reusable objects and their default properties
-- Each object type has predefined collision, interaction, and visual settings

package Prefab_Registry is

   -- Collision types determine how an object responds to contact
   -- None: No collision detection
   -- Solid: Blocks movement through the object
   -- Trigger: Detects contact without blocking movement
   -- Hazard: Represents an object that can cause damage
   type Collision_Type is (None, Solid, Trigger, Hazard);

   -- Interaction types identify actions associated with objects
   -- The corresponding behavior is handled by the game logic
   type Interaction_Type is
     (No_Interaction, Collect, Start_Game, Exit_Game,
      Complete_Level, Environmental);

   -- List of predefined objects available to the game
   -- These types can be referenced by the level loader
   type Object_Type is
     (Empty, Brick_Wall, Ground, Player_Spawn,
      Key_Item, Start_Door, Exit_Door, Basic_Enemy,
      Water, Wooden_Crate, Spikes, Level_Goal, Switch, Gate_Door, Settings_Terminal);

   -- Stores the default properties shared by objects of the same type
   -- Individual objects can maintain separate positions and runtime states
   type Prefab_Definition is record

      Kind          : Object_Type := Empty;
      Collision     : Collision_Type := None;
      Interaction   : Interaction_Type := No_Interaction;

      -- Identifies the texture used to display the object
      -- Sprite_Length specifies the number of characters in Sprite_Name
      Sprite_Name   : String (1 .. 32) := (others => ' ');
      Sprite_Length : Natural range 0 .. 32 := 0;

      -- ASCII character used when graphical rendering is unavailable
      Placeholder   : Character := ' ';

      -- Defines movement capabilities and physics-related properties
      Movable       : Boolean := False;
      Pushable      : Boolean := False;
      Pullable      : Boolean := False;
      Gravity       : Boolean := False;

      -- Indicates whether the object has an animation
      Animated      : Boolean := False;

   end record;

   -- Retrieves the predefined properties for the specified object type
   function Get_Prefab
     (Kind : Object_Type) return Prefab_Definition;

   -- Converts a prefab name from the level file into an object type
   function From_Name
     (Name : String) return Object_Type;

   -- Returns the sprite name without unused spaces
   function Get_Sprite_Name
     (Prefab : Prefab_Definition) return String;

end Prefab_Registry;
