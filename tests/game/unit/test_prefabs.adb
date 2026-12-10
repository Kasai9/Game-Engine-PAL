
with Ada.Text_IO;
with Prefab_Registry;

procedure Test_Prefabs is

   use Ada.Text_IO;
   use Prefab_Registry;

   -- Displays the registered properties of a prefab
   procedure Print_Prefab (Kind : Object_Type) is
      Prefab : constant Prefab_Definition := Get_Prefab (Kind);
   begin
      Put_Line ("Object: " & Object_Type'Image (Prefab.Kind));
      Put_Line ("Collision: " & Collision_Type'Image (Prefab.Collision));
      Put_Line ("Interaction: " & Interaction_Type'Image (Prefab.Interaction));
      Put_Line ("Sprite: " & Get_Sprite_Name (Prefab));
      Put_Line ("Placeholder: " & Prefab.Placeholder'Image);
      Put_Line ("Movable: " & Boolean'Image (Prefab.Movable));
      Put_Line ("Pushable: " & Boolean'Image (Prefab.Pushable));
      Put_Line ("Pullable: " & Boolean'Image (Prefab.Pullable));
      Put_Line ("Gravity: " & Boolean'Image (Prefab.Gravity));
      Put_Line ("Animated: " & Boolean'Image (Prefab.Animated));
      New_Line;
   end Print_Prefab;

begin

   -- Displays all predefined object types
   Put_Line ("PREFAB REGISTRY TEST");
   New_Line;

   for Kind in Object_Type loop
      Print_Prefab (Kind);
   end loop;

   -- Verifies prefab name lookup
   Put_Line ("NAME LOOKUP TEST");
   Put_Line
     ("BRICK_WALL: " &
      Object_Type'Image (From_Name ("BRICK_WALL")));

   Put_Line
     ("KEY_ITEM: " &
      Object_Type'Image (From_Name ("KEY_ITEM")));

end Test_Prefabs;
