
with Level_Data;
with Prefab_Registry;

package body Game_World is

   -- Creates an entity for every non-empty cell in the level.
   procedure Initialize
     (World : out World_State;
      Level : Level_Data.Level_Map)
   is
      use type Prefab_Registry.Object_Type;
   begin
      World :=
        (Level            => Level,
         Entities         => (others => <>),
         Count            => 0,
         Initial_Entities => (others => <>),
         Initial_Count    => 0);

      for Y in 1 .. Level_Data.Height (Level) loop
         for X in 1 .. Level_Data.Width (Level) loop
            declare
               Kind : constant Prefab_Registry.Object_Type :=
                 Level_Data.Prefab_At (Level, X, Y);
            begin
               if Kind /= Prefab_Registry.Empty then
                  World.Count := World.Count + 1;

                  World.Entities (Entity_Id (World.Count)) :=
                    (Id      => Entity_Id (World.Count),
                     Kind    => Kind,
                     X       => X,
                     Y       => Y,
                     Active  => True,
                     Visible => True);
               end if;
            end;
         end loop;
      end loop;

      -- Save the original objects so the world can be reset.
      World.Initial_Entities := World.Entities;
      World.Initial_Count := World.Count;
   end Initialize;

   -- Restores every object to its original state.
   procedure Reset
     (World : in out World_State)
   is
   begin
      World.Entities := World.Initial_Entities;
      World.Count := World.Initial_Count;
   end Reset;

   -- Returns the number of entities in the world.
   function Entity_Count
     (World : World_State) return Natural
   is
   begin
      return World.Count;
   end Entity_Count;

   -- Returns an entity without allowing direct changes to world storage.
   function Get_Entity
     (World : World_State;
      Id    : Entity_Id) return Entity_State
   is
   begin
      if Natural (Id) > World.Count then
         raise Constraint_Error with "Invalid entity ID";
      end if;

      return World.Entities (Id);
   end Get_Entity;

   -- Changes an object's position.
   procedure Set_Entity_Position
     (World : in out World_State;
      Id    : Entity_Id;
      X, Y  : Positive)
   is
   begin
      if Natural (Id) > World.Count then
         raise Constraint_Error with "Invalid entity ID";
      end if;

      if X > Level_Data.Width (World.Level)
        or else Y > Level_Data.Height (World.Level)
      then
         raise Constraint_Error with "Position is outside the level";
      end if;

      World.Entities (Id).X := X;
      World.Entities (Id).Y := Y;
   end Set_Entity_Position;

   -- Changes whether an object is active.
   procedure Set_Entity_Active
     (World  : in out World_State;
      Id     : Entity_Id;
      Active : Boolean)
   is
   begin
      if Natural (Id) > World.Count then
         raise Constraint_Error with "Invalid entity ID";
      end if;

      World.Entities (Id).Active := Active;
   end Set_Entity_Active;

   -- Returns the width of the loaded level.
   function Width
     (World : World_State) return Natural
   is
   begin
      return Level_Data.Width (World.Level);
   end Width;

   -- Returns the height of the loaded level.
   function Height
     (World : World_State) return Natural
   is
   begin
      return Level_Data.Height (World.Level);
   end Height;

end Game_World;
