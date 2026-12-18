with Level_Data;
with Prefab_Registry;
with Sprite_Assets;

package body Game_World is
   function Near_Settings (World : World_State; X, Top, Bottom : Integer) return Boolean is
     (Touches (World, Prefab_Registry.Settings_Terminal, X, Top - 1, Bottom + 1)
      or else Touches (World, Prefab_Registry.Settings_Terminal, X - 1, Top, Bottom)
      or else Touches (World, Prefab_Registry.Settings_Terminal, X + 1, Top, Bottom));

   function Shadows (World : World_State) return Shadow_Replay.Poses.Vector is (World.Actors);

   procedure Set_Shadows (World : in out World_State; Actors : Shadow_Replay.Poses.Vector) is
   begin
      World.Previous_Actors.Move (World.Actors);
      World.Actors := Actors;
      World.New_Poses := True;
   end Set_Shadows;

   function Shadow_Surface (World : World_State; X, Feet, Travel, Scale : Integer)
      return Integer
   is
      Nearest : Integer := Integer'Last;
   begin
      for Actor of World.Actors loop
         declare
            Surface : constant Integer := (Actor.Y - 1) * Scale + Actor.Offset;
         begin
            if Actor.X = X and then Surface in Feet .. Feet + Travel then
               Nearest := Integer'Min (Nearest, Surface);
            end if;
         end;
      end loop;
      return Nearest;
   end Shadow_Surface;

   function Get_Settings (World : World_State) return Level_Data.Gameplay_Settings is
     (Level_Data.Get_Settings (World.Level));

   function Region_At (World : World_State; X, Top, Bottom : Integer) return Natural is
     (Level_Data.Region_At (World.Level, X, Top, Bottom));
   function Message (World : World_State; Id : Positive) return Level_Data.Message_Region is
     (Level_Data.Message (World.Level, Id));

   function Touches
     (World : World_State; Kind : Prefab_Registry.Object_Type;
      X, Top, Bottom : Integer) return Boolean
   is
      use type Prefab_Registry.Object_Type;
   begin
      for I in 1 .. World.Count loop
         declare
            E : Entity_State renames World.Entities (Entity_Id (I));
         begin
            if E.Active and then E.X = X and then E.Y in Top .. Bottom
              and then E.Kind = Kind
            then
               return True;
            end if;
         end;
      end loop;
      return False;
   end Touches;

   function Occupied
     (World : World_State; Cell : Entity_State; X, Top, Bottom : Integer)
      return Boolean
   is
   begin
      if Cell.X = X and then Cell.Y in Top .. Bottom then
         return True;
      end if;
      for Id of World.Crates loop
         declare
            Crate : Entity_State renames World.Entities (Entity_Id (Id));
         begin
            if Crate.Active and then Crate.X = Cell.X and then Crate.Y = Cell.Y then
               return True;
            end if;
         end;
      end loop;
      return False;
   end Occupied;

   function Condition_Met (World : World_State; Gate : Gate_State) return Boolean is
   begin
      case Gate.Condition is
         when Level_Data.All_On =>
            return (for all I of Gate.Inputs => World.Switches (I).On);
         when Level_Data.Any_On =>
            return (for some I of Gate.Inputs => World.Switches (I).On);
         when Level_Data.None_On =>
            return not (for some I of Gate.Inputs => World.Switches (I).On);
      end case;
   end Condition_Met;

   procedure Update_Gates (World : in out World_State; X, Top, Bottom : Integer) is
      Default_Open : constant Boolean :=
        (for some S of World.Switches => S.Config.Id = 0 and then S.On);
   begin
      World.Pending_Close := False;
      for Gate of World.Gates loop
         declare
            Door : Entity_State renames World.Entities (Gate.Entity);
            Open : constant Boolean :=
              (if Gate.Inputs.Is_Empty then Default_Open else Condition_Met (World, Gate));
         begin
            if not Open and then not Door.Active
              and then Occupied (World, Door, X, Top, Bottom)
            then
               -- Retry when the player or crate clears the doorway.
               World.Pending_Close := True;
            else
               Door.Active := not Open;
            end if;
         end;
      end loop;
   end Update_Gates;

   procedure Update_Switches
     (World : in out World_State; X, Top, Bottom : Integer)
   is
      Changed : Boolean := False;
   begin
      for S of World.Switches loop
         declare
            Cell : Entity_State renames World.Entities (S.Entity);
            Touch : constant Boolean :=
              Cell.Active and then Occupied (World, Cell, X, Top, Bottom);
            Before : constant Boolean := S.On;
            Held : Boolean := Touch;
            Entered : Boolean := Touch and then not S.Occupied;
            function On_Cell (P : Shadow_Replay.Pose) return Boolean is
              (Cell.Active and then P.X = Cell.X
               and then Cell.Y in P.Y .. P.Y + Boolean'Pos (P.Offset > 0));
         begin
            for I in World.Actors.First_Index .. World.Actors.Last_Index loop
               if On_Cell (World.Actors (I)) then
                  Held := True;
                  Entered := Entered or else (World.New_Poses and then
                    (I > World.Previous_Actors.Last_Index or else not On_Cell (World.Previous_Actors (I))));
               end if;
            end loop;
            case S.Config.Mode is
               when Level_Data.Toggle =>
                  if Entered then
                     S.On := not S.On;
                  end if;
               when Level_Data.Hold => S.On := Held;
               when Level_Data.Once => S.On := S.On or Held;
            end case;
            S.Occupied := Touch;
            if S.On /= Before then
               Set_Entity_Sprite
                 (World, S.Entity, (if S.On then "switch_on" else "switch_off"));
               Changed := True;
            end if;
         end;
      end loop;
      World.New_Poses := False;
      if Changed or else World.Pending_Close then
         Update_Gates (World, X, Top, Bottom);
      end if;
   end Update_Switches;

   -- Creates entities from every non-empty map cell.
   procedure Initialize
     (World : out World_State;
      Level : Level_Data.Level_Map)
   is
      use type Prefab_Registry.Object_Type;
   begin
      World.Level := Level;
      World.Actors.Clear;
      World.Previous_Actors.Clear;
      World.New_Poses := False;
      World.Count := 0;
      World.Switches.Clear;
      World.Gates.Clear;
      World.Crates.Clear;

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
                  if Kind = Prefab_Registry.Switch then
                     declare
                        Id : constant Entity_Id := Entity_Id (World.Count);
                        Config : constant Level_Data.Switch_Config :=
                          Level_Data.Switch_At (Level, X, Y);
                     begin
                        World.Switches.Append
                          (Switch_State'(Id, Config, Config.Initially_On, False));
                        if Config.Initially_On then
                           Set_Entity_Sprite (World, Id, "switch_on");
                        end if;
                     end;
                  elsif Kind = Prefab_Registry.Wooden_Crate then
                     World.Crates.Append (World.Count);
                  end if;
               end if;
            end;
         end loop;
      end loop;

      -- Translate file IDs once. A gate may precede its switches on the map.
      for I in 1 .. World.Count loop
         declare
            Cell : Entity_State renames World.Entities (Entity_Id (I));
         begin
            if Cell.Kind = Prefab_Registry.Gate_Door then
               declare
                  Config : constant Level_Data.Door_Config :=
                    Level_Data.Door_At (Level, Cell.X, Cell.Y);
                  Gate : Gate_State :=
                    (Cell.Id, Config.Condition, Level_Data.Id_Lists.Empty_Vector);
               begin
                  for Id of Config.Inputs loop
                     for J in 1 .. World.Switches.Last_Index loop
                        if World.Switches (J).Config.Id = Id then
                           Gate.Inputs.Append (J);
                           exit;
                        end if;
                     end loop;
                  end loop;
                  World.Gates.Append (Gate);
               end;
            end if;
         end;
      end loop;
      Update_Gates (World, 0, 0, 0);
      World.Initial_Entities := World.Entities;
      World.Initial_Count := World.Count;
   end Initialize;

   -- Restores the original entities and their states.
   procedure Reset (World : in out World_State) is
   begin
      World.Entities := World.Initial_Entities;
      World.Actors.Clear;
      World.Previous_Actors.Clear;
      World.New_Poses := False;
      World.Count := World.Initial_Count;
      World.Pending_Close := False;
      for S of World.Switches loop
         S.On := S.Config.Initially_On;
         S.Occupied := False;
      end loop;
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
