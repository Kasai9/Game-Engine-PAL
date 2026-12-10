with Ada.Directories;
with Ada.Streams;
with Ada.Streams.Stream_IO;
with Ada.Strings.Unbounded;
with Ada.Text_IO;

with Bedrock.Buffers;
with Bedrock.Colors;
with Yarlib;
with Yarlib.PNG;

with Sprite_Assets;
with Sprite_Placeholder;
with Sprite_Asset_Manager;
with Game_Render_View;
with Prefab_Registry;

procedure Test_Sprite_Assets is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Ada.Directories.File_Kind;

   Scratch : constant String :=
     "tests/output/game/sprite_assets";

   Original_Directory : constant String :=
     Ada.Directories.Current_Directory;

   Long_Key : constant String :=
     "fixture_abcdefghijklmnopqrstuvwx";

   Path    : Unbounded_String;
   Ready   : Boolean := False;
   Created : Boolean := False;
   Saved   : Boolean := False;
   Failed  : Boolean := False;

   procedure Check
     (Condition : Boolean;
      Message   : String)
   is
   begin
      if Condition then
         Put_Line ("PASS: " & Message);
      else
         Put_Line ("FAIL: " & Message);
         Failed := True;
      end if;
   end Check;

   function Read_Bytes (Name : String) return String is
      use Ada.Streams;
      use Ada.Streams.Stream_IO;

      F : Ada.Streams.Stream_IO.File_Type;

      Count : constant Natural :=
        Natural (Ada.Directories.Size (Name));

      Buffer : Stream_Element_Array
        (1 .. Stream_Element_Offset (Count));

      Last : Stream_Element_Offset := 0;

      Result : String (1 .. Count);
   begin
      Open (F, In_File, Name);
      Read (F, Buffer, Last);
      Close (F);

      if Last /= Buffer'Last then
         raise Program_Error with
           "Incomplete file read: " & Name;
      end if;

      for I in Result'Range loop
         Result (I) :=
           Character'Val
             (Integer
               (Buffer (Stream_Element_Offset (I))));
      end loop;

      return Result;
   end Read_Bytes;

   -- This helper operates ONLY inside the dedicated
   -- tests/output test sandbox.
   procedure Clear_Test_File (Key : String) is
      Name : constant String :=
        Sprite_Assets.Sprite_Path (Key);
   begin
      if Ada.Directories.Exists (Name) then
         if Ada.Directories.Kind (Name) /=
           Ada.Directories.Ordinary_File
         then
            raise Program_Error with
              "Unexpected test asset type: " & Name;
         end if;

         Ada.Directories.Delete_File (Name);
      end if;
   end Clear_Test_File;

   procedure Check_Invalid (Key : String) is
   begin
      Sprite_Asset_Manager.Resolve
        (Sprite_Key => Key,
         Path       => Path,
         Ready      => Ready,
         Created    => Created);

      Check
        (not Ready
         and then not Created
         and then Length (Path) = 0,
         "Invalid sprite key rejected: [" & Key & "]");
   end Check_Invalid;

   procedure Set_Item_Sprite
     (Item : in out Game_Render_View.Render_Item;
      Key  : String)
   is
   begin
      Item.Sprite_Override := (others => ' ');

      Item.Sprite_Override
        (1 .. Key'Length) := Key;

      Item.Sprite_Override_Length := Key'Length;
   end Set_Item_Sprite;

begin

   -- All test-generated files belong inside this
   -- isolated ignored directory.
   Ada.Directories.Create_Path (Scratch);
   Ada.Directories.Set_Directory (Scratch);

   -- Remove ONLY previously generated test fixtures
   -- inside this dedicated sandbox. No production
   -- sprite artwork is accessed or deleted.
   Clear_Test_File ("fixture_missing");
   Clear_Test_File ("fixture_direct");
   Clear_Test_File ("fixture_custom");
   Clear_Test_File ("fixture_switch_on");
   Clear_Test_File ("fixture_switch_off");
   Clear_Test_File ("fixture_hidden");
   Clear_Test_File (Long_Key);

   -- Verify universal sprite naming rules.
   Check
     (Sprite_Assets.Is_Valid_Sprite_Key
       ("fixture_missing")
      and then
      Sprite_Assets.Is_Valid_Sprite_Key
        (Long_Key)
      and then Long_Key'Length = 32,
      "Normal and maximum-length sprite keys are valid");

   Check
     (Sprite_Assets.Sprite_Path ("fixture_missing") =
        "game/assets/sprites/fixture_missing.png",
      "Sprite paths use the universal PNG convention");

   Check
     (not Sprite_Assets.Is_Valid_Sprite_Key
       ("../invalid")
      and then
      not Sprite_Assets.Is_Valid_Sprite_Key
        ("Uppercase")
      and then
      not Sprite_Assets.Is_Valid_Sprite_Key
        ("fixture-invalid"),
      "Unsafe sprite names are rejected");

   -- Resolve a sprite that does not exist.
   Sprite_Asset_Manager.Resolve
     (Sprite_Key => "fixture_missing",
      Path       => Path,
      Ready      => Ready,
      Created    => Created);

   Check
     (Ready
      and then Created
      and then To_String (Path) =
        Sprite_Assets.Sprite_Path ("fixture_missing")
      and then Ada.Directories.Exists
        (Sprite_Assets.Sprite_Path ("fixture_missing")),
      "Missing sprite creates a real PNG file");

   -- Repeated resolution must preserve the file.
   if Ready then
      declare
         Original_Bytes : constant String :=
           Read_Bytes
             (Sprite_Assets.Sprite_Path ("fixture_missing"));
      begin
         Sprite_Asset_Manager.Resolve
           (Sprite_Key => "fixture_missing",
            Path       => Path,
            Ready      => Ready,
            Created    => Created);

         Check
           (Ready
            and then not Created
            and then Original_Bytes =
              Read_Bytes
                (Sprite_Assets.Sprite_Path
                  ("fixture_missing")),
            "Repeated resolution preserves PNG bytes");
      end;
   end if;

   -- Test the placeholder generator directly.
   Sprite_Placeholder.Create_Missing_Sprite
     (Sprite_Key => "fixture_direct",
      Ok         => Saved);

   Check
     (Saved
      and then Ada.Directories.Exists
        (Sprite_Assets.Sprite_Path ("fixture_direct")),
      "Placeholder generator creates a PNG directly");

   -- Test the maximum valid sprite-key length.
   Sprite_Asset_Manager.Resolve
     (Sprite_Key => Long_Key,
      Path       => Path,
      Ready      => Ready,
      Created    => Created);

   Check
     (Ready and then Created,
      "32-character sprite key generates an asset");

   -- Create a valid custom image with distinguishable
   -- artwork to verify it is not replaced.
   declare
      Img : Yarlib.Bitmap :=
        Bedrock.Buffers.Make
          (128, 128,
           (R => 12,
            G => 34,
            B => 56,
            A => 255));
   begin
      Bedrock.Buffers.Set
        (Img, 64, 64, Bedrock.Colors.White);

      Yarlib.PNG.Save
        (Img,
         Sprite_Assets.Sprite_Path ("fixture_custom"),
         Saved);

      Check
        (Saved,
         "Custom non-placeholder artwork saved");

      if Saved then
         declare
            Original_Bytes : constant String :=
              Read_Bytes
                (Sprite_Assets.Sprite_Path
                  ("fixture_custom"));
         begin
            Sprite_Asset_Manager.Resolve
              (Sprite_Key => "fixture_custom",
               Path       => Path,
               Ready      => Ready,
               Created    => Created);

            Check
              (Ready
               and then not Created
               and then Original_Bytes =
                 Read_Bytes
                   (Sprite_Assets.Sprite_Path
                     ("fixture_custom")),
               "Existing custom PNG artwork is preserved");
         end;
      end if;
   end;

   -- Verify invalid requests fail without assets.
   Check_Invalid ("");
   Check_Invalid ("../invalid");
   Check_Invalid ("Uppercase");
   Check_Invalid ("fixture-invalid");
   Check_Invalid ("1invalid");
   Check_Invalid
     ("fixture_abcdefghijklmnopqrstuvwxy");

   -- Sprite_Path rejects invalid names explicitly.
   declare
      Rejected : Boolean := False;
   begin
      begin
         declare
            Invalid_Path : constant String :=
              Sprite_Assets.Sprite_Path ("../invalid");
         begin
            pragma Unreferenced (Invalid_Path);
         end;
      exception
         when Constraint_Error =>
            Rejected := True;
      end;

      Check
        (Rejected,
         "Invalid direct path request raises Constraint_Error");
   end;

   -- Non-drawable items must not create PNGs.
   declare
      Item : Game_Render_View.Render_Item;
   begin
      Item.Kind := Prefab_Registry.Wooden_Crate;
      Item.Drawable := False;
      Set_Item_Sprite (Item, "fixture_hidden");

      Game_Render_View.Resolve_Sprite_Asset
        (Item    => Item,
         Path    => Path,
         Ready   => Ready,
         Created => Created);

      Check
        (not Ready
         and then not Created
         and then Length (Path) = 0
         and then not Ada.Directories.Exists
           (Sprite_Assets.Sprite_Path ("fixture_hidden")),
         "Non-drawable items create no sprite asset");
   end;

   -- Separate render objects may select independent
   -- sprite keys while using the same prefab.
   declare
      First_Item  : Game_Render_View.Render_Item;
      Second_Item : Game_Render_View.Render_Item;
   begin
      First_Item.Kind := Prefab_Registry.Wooden_Crate;
      Second_Item.Kind := Prefab_Registry.Wooden_Crate;

      First_Item.Drawable := True;
      Second_Item.Drawable := True;

      First_Item.Source_Id := 101;
      Second_Item.Source_Id := 102;

      Set_Item_Sprite
        (First_Item, "fixture_switch_on");

      Set_Item_Sprite
        (Second_Item, "fixture_switch_off");

      Game_Render_View.Resolve_Sprite_Asset
        (Item    => First_Item,
         Path    => Path,
         Ready   => Ready,
         Created => Created);

      Check
        (Ready
         and then Created
         and then To_String (Path) =
           Sprite_Assets.Sprite_Path ("fixture_switch_on"),
         "First object resolves its selected sprite");

      Game_Render_View.Resolve_Sprite_Asset
        (Item    => Second_Item,
         Path    => Path,
         Ready   => Ready,
         Created => Created);

      Check
        (Ready
         and then Created
         and then To_String (Path) =
           Sprite_Assets.Sprite_Path ("fixture_switch_off"),
         "Second object resolves a different sprite");

      -- Both objects now select the same reusable image.
      Set_Item_Sprite
        (Second_Item, "fixture_switch_on");

      Game_Render_View.Resolve_Sprite_Asset
        (Item    => Second_Item,
         Path    => Path,
         Ready   => Ready,
         Created => Created);

      Check
        (Ready
         and then not Created
         and then To_String (Path) =
           Sprite_Assets.Sprite_Path ("fixture_switch_on")
         and then
         First_Item.Source_Id /= Second_Item.Source_Id,
         "Independent objects reuse a shared PNG asset");
   end;

   Ada.Directories.Set_Directory
     (Original_Directory);

   Put_Line
     ("PNG TEST ASSETS: " &
      "tests/output/game/sprite_assets/game/assets/sprites");

   if Failed then
      raise Program_Error with
        "Sprite asset runtime tests failed";
   end if;

   Put_Line
     ("All sprite asset runtime tests passed.");

exception
   when others =>
      Ada.Directories.Set_Directory
        (Original_Directory);
      raise;

end Test_Sprite_Assets;
