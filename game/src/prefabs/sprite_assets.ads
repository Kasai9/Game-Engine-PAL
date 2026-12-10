package Sprite_Assets is

   -- Paths are relative to the repository root.
   Sprite_Directory : constant String :=
     "game/assets/sprites";

   -- Valid sprite identifiers:
   --   1 through 32 characters
   --   Must begin with a lowercase ASCII letter
   --   Remaining characters may contain lowercase
   --   letters, numbers, or underscores.
   --
   -- Sprite identifiers represent reusable visual assets,
   -- not individual game object instances.
   function Is_Valid_Sprite_Key
     (Key : String) return Boolean;

   -- Returns the PNG path associated with a sprite key.
   --
   -- Example:
   --   "wooden_crate"
   --   -> "game/assets/sprites/wooden_crate.png"
   --
   -- Raises Constraint_Error for invalid sprite keys.
   -- Performs no filesystem operations.
   function Sprite_Path
     (Key : String) return String;

end Sprite_Assets;
