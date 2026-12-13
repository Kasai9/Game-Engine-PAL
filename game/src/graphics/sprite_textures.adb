with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Unchecked_Deallocation;
with Sprite_Images;
with Yarlib.PNG;
with Yarlib.Textures;

package body Sprite_Textures is

   use Ada.Strings.Unbounded;
   use type Yarlib.PNG.Bitmap_Access;

   procedure Free is new Ada.Unchecked_Deallocation
     (Yarlib.Bitmap, Yarlib.PNG.Bitmap_Access);

   Max_Sprites : constant := 64;

   -- One entry per sprite key that has been requested.
   type Slot is record
      Key    : String (1 .. 32) := [others => ' '];
      Length : Natural range 0 .. 32 := 0;
      Ready  : Boolean := False;
      Tex    : Yarlib.Texture;
   end record;

   Slots     : array (1 .. Max_Sprites) of Slot;
   Used      : Natural := 0;
   Tile_Size : Positive := 64;
   Loaded    : Natural := 0;
   Failed    : Natural := 0;

   procedure Report (Message : String);
   procedure Remember (Name : String; Ready : Boolean; Tex : Yarlib.Texture);

   procedure Report (Message : String) is
   begin
      Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error, "sprites: " & Message);
   end Report;

   procedure Remember (Name : String; Ready : Boolean; Tex : Yarlib.Texture) is
   begin
      Used := Used + 1;
      Slots (Used).Key (1 .. Name'Length) := Name;
      Slots (Used).Length := Name'Length;
      Slots (Used).Ready := Ready;
      Slots (Used).Tex := Tex;
      if Ready then
         Loaded := Loaded + 1;
      else
         Failed := Failed + 1;
      end if;
   end Remember;

   procedure Configure (Tile : Positive) is
   begin
      Tile_Size := Tile;
   end Configure;

   procedure Get
     (Item   : Game_Render_View.Render_Item;
      Result : out Yarlib.Texture;
      Found  : out Boolean)
   is
      Name : constant String := Game_Render_View.Sprite_Name (Item);
   begin
      Result := (others => <>);
      Found := False;
      if not Item.Drawable then
         return;
      end if;

      for I in 1 .. Used loop
         if Slots (I).Key (1 .. Slots (I).Length) = Name then
            Result := Slots (I).Tex;
            Found := Slots (I).Ready;
            return;
         end if;
      end loop;

      if Used = Max_Sprites or else Name'Length = 0 or else Name'Length > 32 then
         Report ("no room to load '" & Name & "'");
         return;
      end if;

      declare
         Path    : Unbounded_String;
         Ready   : Boolean;
         Created : Boolean;
         Img     : Yarlib.PNG.Bitmap_Access := null;
         Ok      : Boolean := False;
      begin
         Game_Render_View.Resolve_Sprite_Asset (Item, Path, Ready, Created);
         if Created then
            Report ("'" & Name & "' had no image; wrote a placeholder to " & To_String (Path));
         end if;
         if Ready then
            Sprite_Images.Load_Fitted (To_String (Path), Tile_Size, Img, Ok);
         end if;
         if Ok then
            Result := Yarlib.Textures.Load_Texture (Img.all);
            Free (Img);
            Found := True;
            Remember (Name, True, Result);
         else
            Report ("'" & Name & "' could not be loaded from '" & To_String (Path) & "'");
            Remember (Name, False, Result);
         end if;
      exception
         -- Whatever goes wrong while preparing one sprite must not stop the
         -- game: that sprite is drawn as a visible placeholder instead.
         when others =>
            if Img /= null then
               Free (Img);
            end if;
            Report ("'" & Name & "' could not be prepared");
            Result := (others => <>);
            Found := False;
            Remember (Name, False, Result);
      end;
   end Get;

   function Loaded_Count return Natural is (Loaded);

   function Failed_Count return Natural is (Failed);

end Sprite_Textures;
