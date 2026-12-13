with Ada.Streams.Stream_IO;
with Ada.Unchecked_Deallocation;
with Bedrock.Buffers; use Bedrock.Buffers;
with Interfaces;      use Interfaces;
with Yarlib.PNG.Inflate;

package body Yarlib.PNG is

   use Ada.Streams;

   function CRC32 (Data : Stream_Element_Array) return Unsigned_32;
   function Adler32 (Data : Stream_Element_Array) return Unsigned_32;
   function Be32 (V : Unsigned_32) return Stream_Element_Array;

   Empty : constant Stream_Element_Array (1 .. 0) := [];

   --  CRC-32 (PNG chunks) and Adler-32 (zlib stream), both from the
   --  respective specs, table-free.

   function CRC32 (Data : Stream_Element_Array) return Unsigned_32 is
      C : Unsigned_32 := 16#FFFF_FFFF#;
   begin
      for B of Data loop
         C := C xor Unsigned_32 (B);
         for K in 1 .. 8 loop
            C := (if (C and 1) /= 0 then Shift_Right (C, 1) xor 16#EDB8_8320#
                  else Shift_Right (C, 1));
         end loop;
      end loop;
      return C xor 16#FFFF_FFFF#;
   end CRC32;

   function Adler32 (Data : Stream_Element_Array) return Unsigned_32 is
      A : Unsigned_32 := 1;
      B : Unsigned_32 := 0;
   begin
      for X of Data loop
         A := (A + Unsigned_32 (X)) mod 65_521;
         B := (B + A) mod 65_521;
      end loop;
      return Shift_Left (B, 16) or A;
   end Adler32;

   function Be32 (V : Unsigned_32) return Stream_Element_Array is
     [Stream_Element (Shift_Right (V, 24) and 255), Stream_Element (Shift_Right (V, 16) and 255),
      Stream_Element (Shift_Right (V, 8) and 255), Stream_Element (V and 255)];

   procedure Save (Img : Bitmap; File : String; Ok : out Boolean) is
      use Ada.Streams.Stream_IO;
      F : File_Type;
      W : constant Positive := Width (Img);
      H : constant Positive := Height (Img);
      Row_Bytes : constant Natural := 1 + 4 * W;   --  filter byte + RGBA
      Raw : Stream_Element_Array (1 .. Stream_Element_Offset (Row_Bytes * H));
      P : Stream_Element_Offset := 1;

      procedure Chunk (Kind : String; Data : Stream_Element_Array);
      procedure Chunk (Kind : String; Data : Stream_Element_Array) is
         Body_Bytes : Stream_Element_Array (1 .. Stream_Element_Offset (Kind'Length) + Data'Length);
      begin
         for I in Kind'Range loop
            Body_Bytes (Stream_Element_Offset (I - Kind'First + 1)) :=
              Stream_Element (Character'Pos (Kind (I)));
         end loop;
         Body_Bytes (Stream_Element_Offset (Kind'Length) + 1 .. Body_Bytes'Last) := Data;
         Write (F, Be32 (Unsigned_32 (Data'Length)));
         Write (F, Body_Bytes);
         Write (F, Be32 (CRC32 (Body_Bytes)));
      end Chunk;
   begin
      Ok := False;
      --  Scanlines: filter 0 then RGBA.
      for Y in 0 .. H - 1 loop
         Raw (P) := 0;
         P := P + 1;
         for X in 0 .. W - 1 loop
            declare
               C : constant Color := Get (Img, X, Y);
            begin
               Raw (P) := Stream_Element (C.R);
               Raw (P + 1) := Stream_Element (C.G);
               Raw (P + 2) := Stream_Element (C.B);
               Raw (P + 3) := Stream_Element (C.A);
               P := P + 4;
            end;
         end loop;
      end loop;

      Create (F, Out_File, File);
      Write (F, [137, 80, 78, 71, 13, 10, 26, 10]);
      Chunk ("IHDR", Be32 (Unsigned_32 (W)) & Be32 (Unsigned_32 (H))
                     & [8, 6, 0, 0, 0]);   --  8-bit RGBA, deflate, no filter, no interlace

      --  zlib stream: header, stored deflate blocks of at most 65535
      --  bytes, Adler-32 of the raw data.
      declare
         Max_Block : constant := 65_535;
         Total : constant Natural := Raw'Length;
         Blocks : constant Natural := (Total + Max_Block - 1) / Max_Block;
         Z : Stream_Element_Array
           (1 .. 2 + Stream_Element_Offset (Total + 5 * Blocks) + 4);
         Q : Stream_Element_Offset := 1;
         Done : Natural := 0;
      begin
         Z (1) := 16#78#;
         Z (2) := 16#01#;
         Q := 3;
         while Done < Total loop
            declare
               N : constant Natural := Natural'Min (Max_Block, Total - Done);
               Last : constant Boolean := Done + N = Total;
            begin
               Z (Q) := (if Last then 1 else 0);
               Z (Q + 1) := Stream_Element (N mod 256);
               Z (Q + 2) := Stream_Element (N / 256);
               Z (Q + 3) := Stream_Element ((not Unsigned_16 (N)) mod 256);
               Z (Q + 4) := Stream_Element ((not Unsigned_16 (N)) / 256);
               Z (Q + 5 .. Q + 4 + Stream_Element_Offset (N)) :=
                 Raw (Stream_Element_Offset (Done) + 1 .. Stream_Element_Offset (Done + N));
               Q := Q + 5 + Stream_Element_Offset (N);
               Done := Done + N;
            end;
         end loop;
         Z (Q .. Q + 3) := Be32 (Adler32 (Raw));
         Chunk ("IDAT", Z (1 .. Q + 3));
      end;
      Chunk ("IEND", Empty);
      Close (F);
      Ok := True;
   exception
      when others =>
         Ok := False;
   end Save;

   ---------------------------------------------------------------------
   --  Load
   ---------------------------------------------------------------------

   Max_File   : constant := 128 * 1024 * 1024;
   Max_Pixels : constant := 4096 * 4096;

   type Stream_Access is access Stream_Element_Array;

   procedure Free is new Ada.Unchecked_Deallocation (Stream_Element_Array, Stream_Access);
   procedure Free is new Ada.Unchecked_Deallocation (Bitmap, Bitmap_Access);

   type Palette_Array is array (0 .. 255) of Color;
   type Alpha_Array is array (0 .. 255) of Channel;
   type Key_Array is array (0 .. 2) of Natural;

   --  What the chunks before the pixel data say about the image.
   type Header is record
      Width, Height : Natural := 0;
      Depth         : Natural := 0;
      Kind          : Natural := 0;   --  PNG colour type: 0, 2, 3, 4 or 6
      Interlaced    : Boolean := False;
      Samples       : Natural := 0;   --  samples per pixel
      Palette       : Palette_Array := [others => (0, 0, 0, 255)];
      Palette_Size  : Natural := 0;
      Keyed         : Boolean := False;   --  tRNS colour key for grey or RGB
      Key           : Key_Array := [others => 0];
   end record;

   --  One Adam7 pass: where its first pixel lands and how far apart they are.
   type Pass_Info is record
      X0, Y0, DX, DY : Natural;
   end record;

   Adam7 : constant array (1 .. 7) of Pass_Info :=
     [(0, 0, 8, 8), (4, 0, 8, 8), (0, 4, 4, 8), (2, 0, 4, 4), (0, 2, 2, 4), (1, 0, 2, 2),
      (0, 1, 1, 2)];

   Whole_Image : constant Pass_Info := (0, 0, 1, 1);

   function Read32 (D : Stream_Element_Array; P : Stream_Element_Offset) return Unsigned_32;
   function Paeth (A, B, C : Integer) return Integer;
   function Row_Bytes (H : Header; Pixels : Natural) return Natural;
   function Pass_Width (H : Header; Pass : Pass_Info) return Natural;
   function Pass_Height (H : Header; Pass : Pass_Info) return Natural;
   function Unfilter
     (Raw : in out Stream_Element_Array; Start : Stream_Element_Offset;
      Rows, Row_Size, BPP : Natural) return Boolean;
   function Sample
     (Raw : Stream_Element_Array; Row : Stream_Element_Offset; Depth, Index : Natural)
      return Natural;
   function To_8 (V, Depth : Natural) return Channel;
   procedure Read_Pixel
     (Raw    : Stream_Element_Array;
      Row    : Stream_Element_Offset;
      H      : Header;
      X      : Natural;
      Result : out Color;
      Ok     : in out Boolean);
   function Valid_Format (H : Header; Depth, Kind : Natural) return Boolean;
   procedure Decode (Data : Stream_Element_Array; Img : out Bitmap_Access; Ok : out Boolean);

   function Read32 (D : Stream_Element_Array; P : Stream_Element_Offset) return Unsigned_32 is
     (Shift_Left (Unsigned_32 (D (P)), 24) or Shift_Left (Unsigned_32 (D (P + 1)), 16)
      or Shift_Left (Unsigned_32 (D (P + 2)), 8) or Unsigned_32 (D (P + 3)));

   function Paeth (A, B, C : Integer) return Integer is
      P  : constant Integer := A + B - C;
      PA : constant Integer := abs (P - A);
      PB : constant Integer := abs (P - B);
      PC : constant Integer := abs (P - C);
   begin
      if PA <= PB and then PA <= PC then
         return A;
      elsif PB <= PC then
         return B;
      else
         return C;
      end if;
   end Paeth;

   function Row_Bytes (H : Header; Pixels : Natural) return Natural is
     ((Pixels * H.Samples * H.Depth + 7) / 8);

   function Pass_Width (H : Header; Pass : Pass_Info) return Natural is
     (if H.Width > Pass.X0 then (H.Width - Pass.X0 + Pass.DX - 1) / Pass.DX else 0);

   function Pass_Height (H : Header; Pass : Pass_Info) return Natural is
     (if H.Height > Pass.Y0 then (H.Height - Pass.Y0 + Pass.DY - 1) / Pass.DY else 0);

   --  Undoes the per-row filters in place. Each row is a filter byte and
   --  Row_Size data bytes; BPP is the distance to the previous pixel.
   function Unfilter
     (Raw : in out Stream_Element_Array; Start : Stream_Element_Offset;
      Rows, Row_Size, BPP : Natural) return Boolean
   is
      Stride : constant Stream_Element_Offset := Stream_Element_Offset (Row_Size + 1);
      Back   : constant Stream_Element_Offset := Stream_Element_Offset (BPP);
   begin
      for Y in 0 .. Rows - 1 loop
         declare
            Line   : constant Stream_Element_Offset := Start + Stream_Element_Offset (Y) * Stride;
            Method : constant Stream_Element := Raw (Line);
         begin
            if Method > 4 then
               return False;
            end if;
            for X in 1 .. Row_Size loop
               declare
                  Here : constant Stream_Element_Offset := Line + Stream_Element_Offset (X);
                  A    : constant Natural :=
                    (if X > BPP then Natural (Raw (Here - Back)) else 0);
                  B    : constant Natural :=
                    (if Y > 0 then Natural (Raw (Here - Stride)) else 0);
                  C    : constant Natural :=
                    (if X > BPP and then Y > 0 then Natural (Raw (Here - Stride - Back)) else 0);
                  Add  : Natural;
               begin
                  case Method is
                     when 0      => Add := 0;
                     when 1      => Add := A;
                     when 2      => Add := B;
                     when 3      => Add := (A + B) / 2;
                     when others => Add := Paeth (A, B, C);
                  end case;
                  Raw (Here) := Raw (Here) + Stream_Element (Add mod 256);
               end;
            end loop;
         end;
      end loop;
      return True;
   end Unfilter;

   --  Sample number Index of a row whose data starts at Row.
   function Sample
     (Raw : Stream_Element_Array; Row : Stream_Element_Offset; Depth, Index : Natural)
      return Natural is
   begin
      case Depth is
         when 8 =>
            return Natural (Raw (Row + Stream_Element_Offset (Index)));
         when 16 =>
            return Natural (Raw (Row + Stream_Element_Offset (2 * Index))) * 256
              + Natural (Raw (Row + Stream_Element_Offset (2 * Index + 1)));
         when others =>   --  1, 2 or 4 bits, packed with the first sample in the high bits
            declare
               Bit   : constant Natural := Index * Depth;
               Byte  : constant Natural := Natural (Raw (Row + Stream_Element_Offset (Bit / 8)));
               Shift : constant Natural := 8 - Depth - Bit mod 8;
            begin
               return (Byte / 2 ** Shift) mod 2 ** Depth;
            end;
      end case;
   end Sample;

   --  A sample of any depth as an 8-bit channel.
   function To_8 (V, Depth : Natural) return Channel is
     (case Depth is
         when 8      => Channel (V),
         when 16     => Channel (V / 256),
         when others => Channel (V * 255 / (2 ** Depth - 1)));

   procedure Read_Pixel
     (Raw    : Stream_Element_Array;
      Row    : Stream_Element_Offset;
      H      : Header;
      X      : Natural;
      Result : out Color;
      Ok     : in out Boolean)
   is
      function S (N : Natural) return Natural is (Sample (Raw, Row, H.Depth, H.Samples * X + N));
   begin
      Result := Transparent;
      case H.Kind is
         when 0 =>
            declare
               G : constant Natural := S (0);
               V : constant Channel := To_8 (G, H.Depth);
            begin
               Result := (V, V, V, (if H.Keyed and then G = H.Key (0) then 0 else 255));
            end;
         when 2 =>
            declare
               R : constant Natural := S (0);
               G : constant Natural := S (1);
               B : constant Natural := S (2);
               Clear : constant Boolean :=
                 H.Keyed and then R = H.Key (0) and then G = H.Key (1) and then B = H.Key (2);
            begin
               Result := (To_8 (R, H.Depth), To_8 (G, H.Depth), To_8 (B, H.Depth),
                          (if Clear then 0 else 255));
            end;
         when 3 =>
            declare
               Index : constant Natural := S (0);
            begin
               if Index < H.Palette_Size then
                  Result := H.Palette (Index);
               else
                  Ok := False;
               end if;
            end;
         when 4 =>
            declare
               V : constant Channel := To_8 (S (0), H.Depth);
            begin
               Result := (V, V, V, To_8 (S (1), H.Depth));
            end;
         when others =>
            Result := (To_8 (S (0), H.Depth), To_8 (S (1), H.Depth), To_8 (S (2), H.Depth),
                       To_8 (S (3), H.Depth));
      end case;
   end Read_Pixel;

   --  The depth and colour type combinations the format allows.
   function Valid_Format (H : Header; Depth, Kind : Natural) return Boolean is
     (H.Width in 1 .. Max_Width and then H.Height in 1 .. Max_Height
      and then H.Width * H.Height <= Max_Pixels
      and then (case Kind is
                   when 0      => Depth in 1 | 2 | 4 | 8 | 16,
                   when 2 | 4 | 6 => Depth in 8 | 16,
                   when 3      => Depth in 1 | 2 | 4 | 8,
                   when others => False));

   procedure Decode (Data : Stream_Element_Array; Img : out Bitmap_Access; Ok : out Boolean) is
      Signature : constant Stream_Element_Array (1 .. 8) := [137, 80, 78, 71, 13, 10, 26, 10];

      H           : Header;
      Have_Header : Boolean := False;
      Alpha       : Alpha_Array := [others => 255];
      P           : Stream_Element_Offset := Data'First + 8;
      Z           : Stream_Access := null;
      Z_Len       : Stream_Element_Offset := 0;
      Raw         : Stream_Access := null;
   begin
      Img := null;
      Ok := False;
      if Data'Length < 33 or else Data (Data'First .. Data'First + 7) /= Signature then
         return;
      end if;
      Z := new Stream_Element_Array (1 .. Data'Length);

      --  Chunks: length, type, data, CRC.
      while P + 11 <= Data'Last loop
         declare
            Len  : constant Unsigned_32 := Read32 (Data, P);
            Kind : constant String :=
              [Character'Val (Data (P + 4)), Character'Val (Data (P + 5)),
               Character'Val (Data (P + 6)), Character'Val (Data (P + 7))];
         begin
            if Stream_Element_Offset (Len) > Data'Last - P - 11 then
               raise Constraint_Error;   --  chunk runs past the end of the file
            end if;
            declare
               N     : constant Stream_Element_Offset := Stream_Element_Offset (Len);
               First : constant Stream_Element_Offset := P + 8;
            begin
               if CRC32 (Data (P + 4 .. P + 7 + N)) /= Read32 (Data, P + 8 + N) then
                  raise Constraint_Error;
               end if;
               if Kind = "IHDR" then
                  if N /= 13 or else Have_Header then
                     raise Constraint_Error;
                  end if;
                  H.Width := Natural (Read32 (Data, First));
                  H.Height := Natural (Read32 (Data, First + 4));
                  H.Depth := Natural (Data (First + 8));
                  H.Kind := Natural (Data (First + 9));
                  H.Interlaced := Data (First + 12) = 1;
                  if Data (First + 10) /= 0 or else Data (First + 11) /= 0
                    or else Data (First + 12) > 1
                    or else not Valid_Format (H, H.Depth, H.Kind)
                  then
                     raise Constraint_Error;
                  end if;
                  H.Samples := (case H.Kind is when 0 | 3 => 1, when 4 => 2, when 2 => 3,
                                when others => 4);
                  Have_Header := True;
               elsif not Have_Header then
                  raise Constraint_Error;   --  every other chunk follows IHDR
               elsif Kind = "PLTE" then
                  if N mod 3 /= 0 or else N > 768 then
                     raise Constraint_Error;
                  end if;
                  H.Palette_Size := Natural (N / 3);
                  for I in 0 .. H.Palette_Size - 1 loop
                     H.Palette (I) :=
                       (Channel (Data (First + Stream_Element_Offset (3 * I))),
                        Channel (Data (First + Stream_Element_Offset (3 * I + 1))),
                        Channel (Data (First + Stream_Element_Offset (3 * I + 2))), 255);
                  end loop;
               elsif Kind = "tRNS" then
                  case H.Kind is
                     when 3 =>
                        for I in 0 .. Natural'Min (Natural (N), 256) - 1 loop
                           Alpha (I) := Channel (Data (First + Stream_Element_Offset (I)));
                        end loop;
                     when 0 =>
                        if N >= 2 then
                           H.Keyed := True;
                           H.Key (0) := Natural (Data (First)) * 256 + Natural (Data (First + 1));
                        end if;
                     when 2 =>
                        if N >= 6 then
                           H.Keyed := True;
                           for I in 0 .. 2 loop
                              H.Key (I) :=
                                Natural (Data (First + Stream_Element_Offset (2 * I))) * 256
                                + Natural (Data (First + Stream_Element_Offset (2 * I + 1)));
                           end loop;
                        end if;
                     when others =>
                        null;   --  alpha is in the pixels
                  end case;
               elsif Kind = "IDAT" then
                  Z (Z_Len + 1 .. Z_Len + N) := Data (First .. First + N - 1);
                  Z_Len := Z_Len + N;
               end if;
               P := P + 12 + N;
               exit when Kind = "IEND";
            end;
         end;
      end loop;

      --  The pixel data: a zlib stream (2-byte header, deflate, Adler-32).
      if not Have_Header or else Z_Len < 7
        or else Natural (Z (1)) mod 16 /= 8
        or else (Natural (Z (1)) * 256 + Natural (Z (2))) mod 31 /= 0
        or else (Natural (Z (2)) / 32) mod 2 /= 0
      then
         raise Constraint_Error;
      end if;
      for I in 0 .. H.Palette_Size - 1 loop
         H.Palette (I).A := Alpha (I);
      end loop;

      declare
         Passes   : constant Positive := (if H.Interlaced then 7 else 1);
         BPP      : constant Natural := Natural'Max (1, H.Samples * H.Depth / 8);
         Total    : Natural := 0;
         Count    : Stream_Element_Offset;
         Used     : Stream_Element_Offset;
         Inflated : Boolean;
         Offset   : Stream_Element_Offset;
         Valid    : Boolean := True;
      begin
         for Pass in 1 .. Passes loop
            declare
               Info : constant Pass_Info := (if H.Interlaced then Adam7 (Pass) else Whole_Image);
               W    : constant Natural := Pass_Width (H, Info);
               Rows : constant Natural := Pass_Height (H, Info);
            begin
               if W > 0 and then Rows > 0 then
                  Total := Total + Rows * (Row_Bytes (H, W) + 1);
               end if;
            end;
         end loop;
         Raw := new Stream_Element_Array (1 .. Stream_Element_Offset (Total));
         Inflate.Inflate (Z (3 .. Z_Len), Raw.all, Count, Used, Inflated);
         if not Inflated or else Count /= Raw'Length or else 3 + Used + 3 > Z_Len
           or else Adler32 (Raw.all) /= Read32 (Z.all, 3 + Used)
         then
            raise Constraint_Error;
         end if;

         Img := new Bitmap (Height => Row (H.Height - 1), Width => Column (H.Width - 1));
         Offset := Raw'First;
         for Pass in 1 .. Passes loop
            declare
               Info : constant Pass_Info := (if H.Interlaced then Adam7 (Pass) else Whole_Image);
               W    : constant Natural := Pass_Width (H, Info);
               Rows : constant Natural := Pass_Height (H, Info);
               Size : constant Natural := Row_Bytes (H, W);
               Line : Stream_Element_Offset;
               Pixel : Color;
            begin
               if W > 0 and then Rows > 0 then
                  if not Unfilter (Raw.all, Offset, Rows, Size, BPP) then
                     raise Constraint_Error;
                  end if;
                  for Y in 0 .. Rows - 1 loop
                     Line := Offset + Stream_Element_Offset (Y * (Size + 1)) + 1;
                     for X in 0 .. W - 1 loop
                        Read_Pixel (Raw.all, Line, H, X, Pixel, Valid);
                        Img.Data (Row (Info.Y0 + Y * Info.DY), Column (Info.X0 + X * Info.DX)) :=
                          Pixel;
                     end loop;
                  end loop;
                  Offset := Offset + Stream_Element_Offset (Rows * (Size + 1));
               end if;
            end;
         end loop;
         if not Valid then
            raise Constraint_Error;   --  a palette index beyond the palette
         end if;
      end;
      Ok := True;
      Free (Z);
      Free (Raw);
   exception
      when others =>
         Free (Z);
         Free (Raw);
         if Img /= null then
            Free (Img);
         end if;
         Ok := False;
   end Decode;

   procedure Load (File : String; Img : out Bitmap_Access; Ok : out Boolean) is
      use Ada.Streams.Stream_IO;
      F    : File_Type;
      Data : Stream_Access := null;
      Last : Stream_Element_Offset;
   begin
      Img := null;
      Ok := False;
      Open (F, In_File, File);
      declare
         Size : constant Stream_Element_Count :=
           Stream_Element_Count (Ada.Streams.Stream_IO.Size (F));
      begin
         if Size < 33 or else Size > Max_File then
            Close (F);
            return;
         end if;
         Data := new Stream_Element_Array (1 .. Size);
         Read (F, Data.all, Last);
         Close (F);
         if Last = Size then
            Decode (Data.all, Img, Ok);
         end if;
         Free (Data);
      end;
   exception
      when others =>
         if Is_Open (F) then
            Close (F);
         end if;
         Free (Data);
         Img := null;
         Ok := False;
   end Load;

end Yarlib.PNG;
