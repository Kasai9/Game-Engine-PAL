
-- Stores predefined object properties used throughout the game
-- Object definitions are shared and do not store individual positions

package body Prefab_Registry is

   -- Creates a prefab definition with the specified properties
   -- Optional properties use default values when not provided
   function Create_Prefab
     (Kind        : Object_Type;
      Collision   : Collision_Type;
      Interaction : Interaction_Type;
      Sprite      : String;
      Placeholder : Character;
      Movable     : Boolean := False;
      Pushable    : Boolean := False;
      Pullable    : Boolean := False;
      Gravity     : Boolean := False;
      Animated    : Boolean := False)
      return Prefab_Definition
   is
      Result : Prefab_Definition;
   begin
      if Sprite'Length > Result.Sprite_Name'Length then
         raise Constraint_Error with "Sprite name is too long";
      end if;

      Result.Kind := Kind;
      Result.Collision := Collision;
      Result.Interaction := Interaction;

      Result.Sprite_Length := Sprite'Length;

      if Sprite'Length > 0 then
         Result.Sprite_Name (1 .. Sprite'Length) := Sprite;
      end if;

      Result.Placeholder := Placeholder;
      Result.Movable := Movable;
      Result.Pushable := Pushable;
      Result.Pullable := Pullable;
      Result.Gravity := Gravity;
      Result.Animated := Animated;

      return Result;
   end Create_Prefab;

   -- Returns the default properties assigned to each object type
   function Get_Prefab
     (Kind : Object_Type) return Prefab_Definition
   is
   begin
      case Kind is

         when Empty =>
            return Create_Prefab
              (Empty, None, No_Interaction, "", ' ');

         when Brick_Wall =>
            return Create_Prefab
              (Brick_Wall, Solid, No_Interaction, "brick_wall", '#');

         when Ground =>
            return Create_Prefab
              (Ground, Solid, No_Interaction, "ground", '=');

         when Player_Spawn =>
            return Create_Prefab
              (Player_Spawn, None, No_Interaction, "player", 'S');

         when Key_Item =>
            return Create_Prefab
              (Key_Item, Trigger, Collect, "key", 'K',
               Animated => True);

         when Start_Door =>
            return Create_Prefab
              (Start_Door, Trigger, Start_Game, "start_door", 'B');

         when Exit_Door =>
            return Create_Prefab
              (Exit_Door, Trigger, Exit_Game, "exit_door", 'X');

         when Basic_Enemy =>
            return Create_Prefab
              (Basic_Enemy, Hazard, No_Interaction, "enemy", 'E',
               Movable => True,
               Gravity => True,
               Animated => True);

         when Water =>
            return Create_Prefab
              (Water, Trigger, Environmental, "water", '~',
               Animated => True);

         when Wooden_Crate =>
            return Create_Prefab
              (Wooden_Crate, Solid, No_Interaction, "wooden_crate", 'O',
               Movable => True,
               Pushable => True,
               Pullable => True,
               Gravity => True);

         when Spikes =>
            return Create_Prefab
              (Spikes, Hazard, No_Interaction, "spikes", '^');

         when Level_Goal =>
            return Create_Prefab
              (Level_Goal, Trigger, Complete_Level, "goal", 'G');

         when Switch =>
            return Create_Prefab
              (Switch, Trigger, Environmental, "switch_off", 'T');

         when Settings_Terminal =>
            return Create_Prefab (Settings_Terminal, Trigger, Environmental, "switch_on", '@');

         when Gate_Door =>
            return Create_Prefab
              (Gate_Door, Solid, Environmental, "exit_door", 'D');

      end case;
   end Get_Prefab;

   -- Finds an object type using its registered name
   -- Unknown object names produce an error
   function From_Name
     (Name : String) return Object_Type
   is
   begin
      for Kind in Object_Type loop
         if Name = Object_Type'Image (Kind) then
            return Kind;
         end if;
      end loop;

      raise Constraint_Error with "Unknown prefab: " & Name;
   end From_Name;

   -- Returns the sprite identifier without trailing spaces
   function Get_Sprite_Name
     (Prefab : Prefab_Definition) return String
   is
   begin
      return Prefab.Sprite_Name (1 .. Prefab.Sprite_Length);
   end Get_Sprite_Name;

end Prefab_Registry;
