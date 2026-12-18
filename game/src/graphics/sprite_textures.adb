with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Unchecked_Deallocation;
with Sprite_Assets;
with Game_Themes;
with Sprite_Images;
with Yarlib.PNG;
with Yarlib.Textures;

package body Sprite_Textures is
   use type Yarlib.PNG.Bitmap_Access;
   procedure Free is new Ada.Unchecked_Deallocation (Yarlib.Bitmap, Yarlib.PNG.Bitmap_Access);

   type Slot is record
      Path : Unbounded_String;
      Ready : Boolean := False;
      Optional_Miss : Boolean := False;
      Tex : Yarlib.Texture;
   end record;
   -- Successful uploads live for the window lifetime. Negative cache entries
   -- also have a bound, so missing optional frames are not retried per draw.
   Slots : array (1 .. 2 * Yarlib.Max_Textures) of Slot;
   Used, Loaded, Failed : Natural := 0;
   Tile_Size : Positive := 64;
   Cached_Theme : Unbounded_String;

   procedure Configure (Tile : Positive) is
   begin
      Tile_Size := Tile;
   end Configure;

   procedure Try_Path (Path : String; Result : out Yarlib.Texture; Found : out Boolean;
                       Optional : Boolean := False) is
      Img : Yarlib.PNG.Bitmap_Access := null;
      Good : Boolean;
   begin
      Result := (others => <>);
      Found := False;
      for I in 1 .. Used loop
         if Slots (I).Path = Path then
            Result := Slots (I).Tex;
            Found := Slots (I).Ready;
            return;
         end if;
      end loop;
      if Used = Slots'Last or else Loaded >= Yarlib.Max_Textures - 1 then
         return;
      end if;
      Used := Used + 1;
      Slots (Used).Path := To_Unbounded_String (Path);
      Slots (Used).Optional_Miss := Optional;
      Sprite_Images.Load_Fitted (Path, Tile_Size, Img, Good);
      if Good then
         Result := Yarlib.Textures.Load_Texture (Img.all);
         Free (Img);
         Slots (Used).Tex := Result;
         Slots (Used).Ready := True;
         Slots (Used).Optional_Miss := False;
         Loaded := Loaded + 1;
         Found := True;
      elsif not Optional then
         Failed := Failed + 1;
         Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error, "Sprite unavailable: " & Path);
      end if;
   exception
      when others =>
         Free (Img);
         Failed := Failed + 1;
   end Try_Path;

   procedure Try_Asset (Relative : String; Result : out Yarlib.Texture; Found : out Boolean) is
      Theme : constant String := Game_Themes.Current;
   begin
      -- Relative comes only from a validated sprite key or the clip library.
      if Theme /= Cached_Theme then
         declare
            Kept : Natural := 0;
         begin
            for I in 1 .. Used loop
               if not Slots (I).Optional_Miss then
                  Kept := Kept + 1;
                  if Kept /= I then
                     Slots (Kept) := Slots (I);
                  end if;
               end if;
            end loop;
            Slots (Kept + 1 .. Used) := [others => (others => <>)];
            Used := Kept;
         end;
         Cached_Theme := To_Unbounded_String (Theme);
      end if;
      if Theme /= "default" then
         Try_Path (Game_Themes.Theme_Root & "/" & Theme & "/" & Relative,
                   Result, Found, Optional => True);
         if Found then
            return;
         end if;
      end if;
      Try_Path (Sprite_Assets.Sprite_Directory & "/" & Relative, Result, Found);
   end Try_Asset;

   procedure Get (Item : Game_Render_View.Render_Item; Result : out Yarlib.Texture;
                  Found : out Boolean) is
      Key : constant String := Game_Render_View.Sprite_Name (Item);
   begin
      if Item.Drawable and then Sprite_Assets.Is_Valid_Sprite_Key (Key) then
         Try_Asset (Key & ".png", Result, Found);
      else
         Found := False;
         Result := (others => <>);
      end if;
   end Get;

   procedure Get_Frame
     (Item : Game_Render_View.Render_Item; Kind : Game_Animation.Clip;
      Index : Game_Animation.Frame_Index; Result : out Yarlib.Texture; Found : out Boolean) is
   begin
      Try_Asset (Game_Animation.Relative_File (Kind, Index), Result, Found);
      if not Found then
         Get (Item, Result, Found);
      end if;
   end Get_Frame;

   function Loaded_Count return Natural is (Loaded);
   function Failed_Count return Natural is (Failed);
end Sprite_Textures;
