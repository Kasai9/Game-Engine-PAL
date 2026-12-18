with Level_Data;
with Prefab_Registry;
with Ada.Containers.Vectors;
with Shadow_Replay;

-- Stores the objects and current state of a loaded game level.
package Game_World is

   -- Each object has its own ID, even if several use the same prefab.
   type Entity_Id is new Positive;

   -- The maximum number of objects supported in a level.
   Max_Entities : constant Positive :=
     Level_Data.Max_Width * Level_Data.Max_Height;

   -- Stores an individual object's current state.
   type Entity_State is record
      Id      : Entity_Id := Entity_Id'First;
      Kind    : Prefab_Registry.Object_Type := Prefab_Registry.Empty;
      X       : Positive := 1;
      Y       : Positive := 1;
      Active  : Boolean := True;
      Visible : Boolean := True;
      -- Optional visual override for this specific entity.
      -- Length zero means use the default prefab sprite.
      -- Multiple entities may reference the same sprite key.
      Sprite_Override : String (1 .. 32) :=
        (others => ' ');
      Sprite_Override_Length : Natural range 0 .. 32 := 0;
   end record;

   -- Holds the map and all objects created from it.
   type World_State is private;

   function Shadows (World : World_State) return Shadow_Replay.Poses.Vector;
   procedure Set_Shadows (World : in out World_State; Actors : Shadow_Replay.Poses.Vector);
   -- Nearest one-way surface crossed by the feet in a downward sweep.
   function Shadow_Surface (World : World_State; X, Feet, Travel, Scale : Integer)
      return Integer;

   function Get_Settings (World : World_State) return Level_Data.Gameplay_Settings;
   function Region_At (World : World_State; X, Top, Bottom : Integer) return Natural;
   function Message (World : World_State; Id : Positive) return Level_Data.Message_Region;

   -- Creates a new world from an already loaded level.
   procedure Initialize
     (World : out World_State;
      Level : Level_Data.Level_Map);

   -- Restores the world to its initial state.
   procedure Reset
     (World : in out World_State);

   -- Sample the one-tile player's occupied rows and all active crates.
   procedure Update_Switches
     (World : in out World_State; X, Top, Bottom : Integer);

   function Touches
     (World : World_State; Kind : Prefab_Registry.Object_Type;
      X, Top, Bottom : Integer) return Boolean;

   function Near_Settings (World : World_State; X, Top, Bottom : Integer) return Boolean;

   -- Returns the number of objects currently stored.
   function Entity_Count
     (World : World_State) return Natural;

   -- Returns a copy of an object by its ID.
   function Get_Entity
     (World : World_State;
      Id    : Entity_Id) return Entity_State;

   -- Changes an object's position in the world.
   procedure Set_Entity_Position
     (World : in out World_State;
      Id    : Entity_Id;
      X, Y  : Positive);

   -- Changes whether an object is active.
   procedure Set_Entity_Active
     (World  : in out World_State;
      Id     : Entity_Id;
      Active : Boolean);

   -- Changes whether an object should be rendered.
   procedure Set_Entity_Visible
     (World   : in out World_State;
      Id      : Entity_Id;
      Visible : Boolean);

   -- Sets this entity's current visual sprite.
   -- An empty key restores the prefab's default sprite.
   -- Nonempty keys must satisfy Sprite_Assets validation.
   -- Invalid keys or entity IDs raise Constraint_Error.
   -- Does not create files or change gameplay properties.
   procedure Set_Entity_Sprite
     (World      : in out World_State;
      Id         : Entity_Id;
      Sprite_Key : String);

   -- Checks whether a position is blocked by an active solid object.
   -- Positions outside the level are always blocked.
   function Is_Blocked
     (World : World_State;
      X, Y  : Integer) return Boolean;

   -- Returns the loaded map's dimensions.
   function Width
     (World : World_State) return Natural;

   function Height
     (World : World_State) return Natural;

private

   type Entity_Array is
     array (Entity_Id range 1 .. Entity_Id (Max_Entities))
       of Entity_State;

   type Switch_State is record
      Entity : Entity_Id;
      Config : Level_Data.Switch_Config;
      On, Occupied : Boolean := False;
   end record;
   type Gate_State is record
      Entity : Entity_Id;
      Condition : Level_Data.Door_Condition;
      -- Indices into this world's switches. Empty selects the default group.
      Inputs : Level_Data.Id_Lists.Vector;
   end record;
   package Switch_Lists is new Ada.Containers.Vectors (Positive, Switch_State);
   package Gate_Lists is new Ada.Containers.Vectors (Positive, Gate_State);

   type World_State is record
      Level : Level_Data.Level_Map;
      Switches : Switch_Lists.Vector;
      Gates    : Gate_Lists.Vector;
      Crates   : Level_Data.Id_Lists.Vector;
      Pending_Close : Boolean := False;
      Actors, Previous_Actors : Shadow_Replay.Poses.Vector;
      New_Poses : Boolean := False;

      Entities : Entity_Array;
      Count    : Natural range 0 .. Max_Entities := 0;

      -- Preserves the initial objects for a complete reset.
      Initial_Entities : Entity_Array;
      Initial_Count    : Natural range 0 .. Max_Entities := 0;
   end record;

end Game_World;
