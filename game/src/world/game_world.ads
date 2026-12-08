with Level_Data;
with Prefab_Registry;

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
   end record;

   -- Holds the map and all objects created from it.
   type World_State is private;

   -- Creates a new world from an already loaded level.
   procedure Initialize
     (World : out World_State;
      Level : Level_Data.Level_Map);

   -- Restores the world to its initial state.
   procedure Reset
     (World : in out World_State);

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

   type World_State is record
      Level : Level_Data.Level_Map;

      Entities : Entity_Array;
      Count    : Natural range 0 .. Max_Entities := 0;

      -- Preserves the initial objects for a complete reset.
      Initial_Entities : Entity_Array;
      Initial_Count    : Natural range 0 .. Max_Entities := 0;
   end record;

end Game_World;