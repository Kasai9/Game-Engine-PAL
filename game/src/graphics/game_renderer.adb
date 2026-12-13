with Bedrock;        use Bedrock;
with Bedrock.Colors; use Bedrock.Colors;
with Game_Render_View;
with Prefab_Registry;
with Screen_Layout;
with Sprite_Textures;
with Yarlib;
with Yarlib.Core;
with Yarlib.Shapes;
with Yarlib.Textures;

package body Game_Renderer is

   use type Prefab_Registry.Object_Type;

   -- Colors behind and around the level.
   Backdrop  : constant Color := (R => 17, G => 20, B => 34, A => 255);
   Level_Sky : constant Color := (R => 63, G => 98, B => 150, A => 255);

   -- An object that moves more than this many cells in one tick has been
   -- placed, not moved, and is drawn at its new position without gliding.
   Glide_Limit : constant := 4;

   Slot_Count : constant Positive := Game_World.Max_Entities + 1;

   type Item_Array is array (1 .. Slot_Count) of Game_Render_View.Render_Item;

   type Cell is record
      X, Y : Integer := 1;
   end record;

   type Cell_Array is array (1 .. Slot_Count) of Cell;

   -- What the last two ticks looked like. Slot 1 is the player.
   Latest   : Item_Array;
   Earlier  : Cell_Array;
   Items    : Natural := 0;

   Columns  : Positive := 1;
   Rows     : Positive := 1;
   Tile     : Positive := Screen_Layout.Max_Tile;
   Window_W : Positive := 1;
   Window_H : Positive := 1;

   procedure Take
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State);

   procedure Draw_Sprite
     (Item  : Game_Render_View.Render_Item;
      X, Y  : Integer;
      Size  : Positive);

   procedure Take
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State)
   is
      Count : constant Positive := Game_Render_View.Item_Count (World);
   begin
      for I in 1 .. Count loop
         Latest (I) := Game_Render_View.Get_Item (World, Player, I);
      end loop;
      Items := Count;
   end Take;

   procedure Initialize
     (World         : Game_World.World_State;
      Player        : Player_Logic.Player_State;
      Window_Width  : Positive;
      Window_Height : Positive)
   is
   begin
      Columns := Positive'Max (1, Game_World.Width (World));
      Rows := Positive'Max (1, Game_World.Height (World));
      Window_W := Window_Width;
      Window_H := Window_Height;
      Tile := Screen_Layout.Choose_Tile (Columns, Rows, Window_Width, Window_Height);
      Sprite_Textures.Configure (Tile);
      Take (World, Player);
      for I in 1 .. Items loop
         Earlier (I) := (Latest (I).X, Latest (I).Y);
      end loop;
   end Initialize;

   procedure Snapshot
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State)
   is
   begin
      for I in 1 .. Items loop
         Earlier (I) := (Latest (I).X, Latest (I).Y);
      end loop;
      Take (World, Player);
   end Snapshot;

   -- Draws one object's sprite, or a bright magenta box when its image is
   -- unavailable, so that a missing asset is never an invisible object.
   procedure Draw_Sprite
     (Item  : Game_Render_View.Render_Item;
      X, Y  : Integer;
      Size  : Positive)
   is
      Tex   : Yarlib.Texture;
      Found : Boolean;
   begin
      Sprite_Textures.Get (Item, Tex, Found);
      if Found then
         Yarlib.Textures.Draw_Texture_Pro
           (T        => Tex,
            Source   => (0.0, 0.0, Scalar (Tex.Width), Scalar (Tex.Height)),
            Dest     => (Scalar (X), Scalar (Y), Scalar (Size), Scalar (Size)),
            Origin   => (0.0, 0.0),
            Rotation => 0.0);
      else
         Yarlib.Shapes.Draw_Rectangle (X, Y, Size, Size, Magenta);
         Yarlib.Shapes.Draw_Rectangle_Lines (X, Y, Size, Size, Black);
      end if;
   end Draw_Sprite;

   procedure Draw
     (Blend     : Natural;
      Collected : Natural)
   is
      -- Where an object is drawn along one axis: gliding from its earlier
      -- cell to its latest one, unless it was placed rather than moved.
      function Glide (Before, Now, Offset : Integer) return Integer is
        (if abs (Now - Before) > Glide_Limit
         then Screen_Layout.Cell_To_Pixel (Now, Tile, Offset)
         else Screen_Layout.Lerp
           (Screen_Layout.Cell_To_Pixel (Before, Tile, Offset),
            Screen_Layout.Cell_To_Pixel (Now, Tile, Offset), Blend));

      Focus_X : constant Integer :=
        Screen_Layout.Lerp
          (Screen_Layout.Cell_To_Pixel (Earlier (1).X, Tile, 0) + Tile / 2,
           Screen_Layout.Cell_To_Pixel (Latest (1).X, Tile, 0) + Tile / 2, Blend);
      Focus_Y : constant Integer :=
        Screen_Layout.Lerp
          (Screen_Layout.Cell_To_Pixel (Earlier (1).Y, Tile, 0) + Tile / 2,
           Screen_Layout.Cell_To_Pixel (Latest (1).Y, Tile, 0) + Tile / 2, Blend);

      Offset_X : constant Integer :=
        Screen_Layout.Axis_Offset (Columns * Tile, Window_W, Focus_X);
      Offset_Y : constant Integer :=
        Screen_Layout.Axis_Offset (Rows * Tile, Window_H, Focus_Y);

      procedure Draw_Item (I : Positive);

      procedure Draw_Item (I : Positive) is
         Item : Game_Render_View.Render_Item renames Latest (I);
      begin
         if Item.Drawable then
            declare
               X : constant Integer := Glide (Earlier (I).X, Item.X, Offset_X);
               Y : constant Integer := Glide (Earlier (I).Y, Item.Y, Offset_Y);
            begin
               if X < Window_W and then X + Tile > 0
                 and then Y < Window_H and then Y + Tile > 0
               then
                  Draw_Sprite (Item, X, Y, Tile);
               end if;
            end;
         end if;
      end Draw_Item;

      Icon : constant Positive := Positive'Max (16, Tile / 2);
      Key  : constant Game_Render_View.Render_Item :=
        (Kind => Prefab_Registry.Key_Item, Drawable => True, others => <>);
   begin
      Yarlib.Core.Clear_Background (Backdrop);
      Yarlib.Shapes.Draw_Rectangle
        (Offset_X, Offset_Y, Columns * Tile, Rows * Tile, Level_Sky);

      for I in 2 .. Items loop
         Draw_Item (I);
      end loop;
      Draw_Item (1);

      for N in 1 .. Collected loop
         exit when 8 + N * (Icon + 6) > Window_W;
         Draw_Sprite (Key, 8 + (N - 1) * (Icon + 6), 8, Icon);
      end loop;
   end Draw;

   function Tile_Size return Positive is (Tile);

end Game_Renderer;
