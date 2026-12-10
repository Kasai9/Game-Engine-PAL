package Sprite_Placeholder is

   Placeholder_Width  : constant Positive := 128;
   Placeholder_Height : constant Positive := 128;

   -- Creates a PNG for a missing sprite key.
   -- The path is supplied by Sprite_Assets.Sprite_Path.
   -- Existing files are never intentionally overwritten.
   --
   -- Ok = True only when a new PNG is saved successfully.
   -- Ok = False when the file already exists or creation fails.
   -- Invalid sprite keys are rejected with Ok = False.
   procedure Create_Missing_Sprite
     (Sprite_Key : String;
      Ok         : out Boolean);

end Sprite_Placeholder;
