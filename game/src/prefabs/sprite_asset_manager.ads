with Ada.Strings.Unbounded;

package Sprite_Asset_Manager is

   -- Resolves a sprite key to its expected PNG path.
   --
   -- If the file already exists as an ordinary file,
   -- it is preserved without modification.
   --
   -- If the file does not exist, a placeholder PNG
   -- is created using Sprite_Placeholder.
   --
   -- Path contains the resolved path when the key is valid.
   -- Path is empty when the key is invalid.
   --
   -- Ready is True when the path identifies an existing
   -- ordinary file after resolution.
   --
   -- Created is True only when this call successfully
   -- generated a new placeholder PNG.
   --
   -- This package does not decode PNGs or render textures.
   -- It does not validate PNG contents.
   procedure Resolve
     (Sprite_Key : String;
      Path       : out Ada.Strings.Unbounded.Unbounded_String;
      Ready      : out Boolean;
      Created    : out Boolean);

end Sprite_Asset_Manager;
