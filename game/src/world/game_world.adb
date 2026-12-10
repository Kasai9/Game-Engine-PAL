with Level_Data;
with Prefab_Registry;
with Sprite_Assets;

package body Game_World is

   -- Creates entities from every non-empty map cell.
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
                    (Id                     => Entity_Id (World.Count),
                     Kind                   => Kind,
                     X                      => X,
                     Y                      => Y,
                     Active                 => True,
                     Visible                => True,
                     Sprite_Override        => (others => ' '),
                     Sprite_Override_Length => 0);
               end if;
            end;
         end loop;
      end loop;

      World.Initial_Entities := World.Entities;
      World.Initial_Count := World.Count;
   end Initialize;

   -- Restores the original entities and their states.
   procedure Reset (World : in out World_State) is
   begin
      World.Entities := World.Initial_Entities;
      World.Count := World.Initial_Count;
   end Reset;

   function Entity_Count
     (World : World_State) return Natural
   is
   begin
      return World.Count;
   end Entity_Count;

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

   -- Updates the current position of an entity.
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

   -- Enables or disables an entity.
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

   -- Controls whether an entity should be drawn.
   procedure Set_Entity_Visible
     (World   : in out World_State;
      Id      : Entity_Id;
      Visible : Boolean)
   is
   begin
      if Natural (Id) > World.Count then
         raise Constraint_Error with "Invalid entity ID";
      end if;

      World.Entities (Id).Visible := Visible;
   end Set_Entity_Visible;

   procedure Set_Entity_Sprite
     (World      : in out World_State;
      Id         : Entity_Id;
      Sprite_Key : String)
   is
   begin
      if Natural (Id) > World.Count then
         raise Constraint_Error with "Invalid entity ID";
      end if;

      -- Empty input restores the original prefab sprite.
      -- Other keys follow the universal PNG naming contract.
      if Sprite_Key'Length /= 0
        and then not Sprite_Assets.Is_Valid_Sprite_Key
          (Sprite_Key)
      then
         raise Constraint_Error with "Invalid sprite key";
      end if;

      -- Clear any previous override before storing a new one.
      World.Entities (Id).Sprite_Override :=
        (others => ' ');

      if Sprite_Key'Length > 0 then
         World.Entities (Id).Sprite_Override
           (1 .. Sprite_Key'Length) := Sprite_Key;
      end if;

      World.Entities (Id).Sprite_Override_Length :=
        Sprite_Key'Length;
   end Set_Entity_Sprite;

   -- Checks active solid entities at their current positions.
   function Is_Blocked
     (World : World_State;
      X, Y  : Integer) return Boolean
   is
      use type Prefab_Registry.Collision_Type;
   begin
      -- Positions outside the level are always blocked.
      if X < 1 or else Y < 1
        or else X > Width (World)
        or else Y > Height (World)
      then
         return True;
      end if;

      -- Check every active entity's current position.
      for I in 1 .. World.Count loop
         declare
            Entity : constant Entity_State :=
              World.Entities (Entity_Id (I));

            Prefab : constant Prefab_Registry.Prefab_Definition :=
              Prefab_Registry.Get_Prefab (Entity.Kind);
         begin
            if Entity.Active
              and then Entity.X = X
              and then Entity.Y = Y
              and then Prefab.Collision = Prefab_Registry.Solid
            then
               return True;
            end if;
         end;
      end loop;

      return False;
   end Is_Blocked;

   function Width
     (World : World_State) return Natural
   is
   begin
      return Level_Data.Width (World.Level);
   end Width;

   function Height
     (World : World_State) return Natural
   is
   begin
      return Level_Data.Height (World.Level);
   end Height;

end Game_World;