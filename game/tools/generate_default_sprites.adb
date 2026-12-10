with Ada.Text_IO;
with Ada.Strings.Unbounded;

with Prefab_Registry;
with Sprite_Asset_Manager;

procedure Generate_Default_Sprites is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Prefab_Registry.Object_Type;

   Requested_Count : Natural := 0;
   Created_Count   : Natural := 0;
   Existing_Count  : Natural := 0;
   Failed_Count    : Natural := 0;

   procedure Ensure_Sprite (Key : String) is

      Path    : Unbounded_String;
      Ready   : Boolean := False;
      Created : Boolean := False;

   begin

      Requested_Count := Requested_Count + 1;

      Sprite_Asset_Manager.Resolve
        (Sprite_Key => Key,
         Path       => Path,
         Ready      => Ready,
         Created    => Created);

      if Ready and then Created then

         Created_Count := Created_Count + 1;

         Put_Line
           ("CREATED: " & To_String (Path));

      elsif Ready then

         Existing_Count := Existing_Count + 1;

         Put_Line
           ("EXISTS:  " & To_String (Path));

      else

         Failed_Count := Failed_Count + 1;

         Put_Line
           ("FAILED:  " & Key);

      end if;

   end Ensure_Sprite;

begin

   Put_Line ("Game Engine PAL - Default Sprite Assets");
   Put_Line ("Asset directory: game/assets/sprites/");
   New_Line;

   -- Enumerate all registered prefab types.
   -- Empty space has no graphical sprite.
   for Kind in Prefab_Registry.Object_Type loop

      if Kind /= Prefab_Registry.Empty then

         declare

            Prefab : constant
              Prefab_Registry.Prefab_Definition :=
                Prefab_Registry.Get_Prefab (Kind);

            Key : constant String :=
              Prefab_Registry.Get_Sprite_Name (Prefab);

         begin

            if Key'Length = 0 then

               Failed_Count := Failed_Count + 1;

               Put_Line
                 ("FAILED: No sprite key for " &
                  Prefab_Registry.Object_Type'Image
                    (Kind));

            else

               Ensure_Sprite (Key);

            end if;

         end;

      end if;

   end loop;

   -- Additional visual state names already used by the
   -- per-entity sprite override interface.
   -- These do not create new prefab types.
   Ensure_Sprite ("switch_on");
   Ensure_Sprite ("switch_off");

   New_Line;

   Put_Line
     ("Requested:" & Natural'Image (Requested_Count));

   Put_Line
     ("Created:  " & Natural'Image (Created_Count));

   Put_Line
     ("Existing: " & Natural'Image (Existing_Count));

   Put_Line
     ("Failed:   " & Natural'Image (Failed_Count));

   if Failed_Count /= 0 then

      raise Program_Error with
        "Default sprite generation failed";

   end if;

   Put_Line
     ("All default sprite assets are ready.");

end Generate_Default_Sprites;
