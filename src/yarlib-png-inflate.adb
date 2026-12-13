with Interfaces; use Interfaces;

package body Yarlib.PNG.Inflate is

   Max_Bits  : constant := 15;
   Max_Codes : constant := 288;

   type Count_Array is array (0 .. Max_Bits) of Natural;
   type Symbol_Array is array (0 .. Max_Codes - 1) of Natural;
   type Length_Array is array (Natural range <>) of Natural;

   --  A canonical Huffman code: how many codes there are of each length,
   --  and the symbols in code order.
   type Huffman is record
      Count  : Count_Array := [others => 0];
      Symbol : Symbol_Array := [others => 0];
   end record;

   Length_Base : constant array (0 .. 28) of Natural :=
     [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115,
      131, 163, 195, 227, 258];

   Length_Extra : constant array (0 .. 28) of Natural :=
     [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];

   Distance_Base : constant array (0 .. 29) of Natural :=
     [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537,
      2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577];

   Distance_Extra : constant array (0 .. 29) of Natural :=
     [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12,
      13, 13];

   --  The order in which a dynamic block stores its code-length code.
   Code_Order : constant array (0 .. 18) of Natural :=
     [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];

   Data_Error : exception;

   procedure Build (H : out Huffman; Lengths : Length_Array; Left : out Integer);

   --  Builds the code for symbols 0 .. Lengths'Length - 1 from their code
   --  lengths. Left is 0 for a complete code, positive for an incomplete
   --  one and negative for an over-subscribed (invalid) one.
   procedure Build (H : out Huffman; Lengths : Length_Array; Left : out Integer) is
      Offsets : array (0 .. Max_Bits) of Natural := [others => 0];
   begin
      H.Count := [others => 0];
      H.Symbol := [others => 0];
      for Length of Lengths loop
         H.Count (Length) := H.Count (Length) + 1;
      end loop;
      if H.Count (0) = Lengths'Length then
         Left := 0;   --  no codes at all: complete, and never decoded
         return;
      end if;
      Left := 1;
      for Len in 1 .. Max_Bits loop
         Left := Left * 2 - H.Count (Len);
         if Left < 0 then
            return;
         end if;
      end loop;
      for Len in 1 .. Max_Bits - 1 loop
         Offsets (Len + 1) := Offsets (Len) + H.Count (Len);
      end loop;
      for I in Lengths'Range loop
         if Lengths (I) /= 0 then
            H.Symbol (Offsets (Lengths (I))) := I - Lengths'First;
            Offsets (Lengths (I)) := Offsets (Lengths (I)) + 1;
         end if;
      end loop;
   end Build;

   procedure Inflate
     (Input  : Stream_Element_Array;
      Output : out Stream_Element_Array;
      Count  : out Stream_Element_Offset;
      Used   : out Stream_Element_Offset;
      Ok     : out Boolean)
   is
      In_Pos  : Stream_Element_Offset := Input'First;
      Out_Pos : Stream_Element_Offset := Output'First;
      Bit_Buf : Unsigned_32 := 0;
      Bit_Cnt : Natural := 0;
      Last    : Natural;

      function Bits (Need : Natural) return Natural;
      function Decode (H : Huffman) return Natural;
      procedure Codes (Lencode, Distcode : Huffman);
      procedure Stored;
      procedure Fixed;
      procedure Dynamic;

      --  The next Need bits of the stream, least significant first.
      function Bits (Need : Natural) return Natural is
         Val : Unsigned_32 := Bit_Buf;
      begin
         while Bit_Cnt < Need loop
            if In_Pos > Input'Last then
               raise Data_Error;
            end if;
            Val := Val or Shift_Left (Unsigned_32 (Input (In_Pos)), Bit_Cnt);
            In_Pos := In_Pos + 1;
            Bit_Cnt := Bit_Cnt + 8;
         end loop;
         Bit_Buf := Shift_Right (Val, Need);
         Bit_Cnt := Bit_Cnt - Need;
         return Natural (Val and (Shift_Left (1, Need) - 1));
      end Bits;

      --  One symbol, read bit by bit down the canonical code.
      function Decode (H : Huffman) return Natural is
         Code  : Integer := 0;
         First : Integer := 0;
         Index : Integer := 0;
         Cnt   : Integer;
      begin
         for Len in 1 .. Max_Bits loop
            Code := Code + Bits (1);
            Cnt := H.Count (Len);
            if Code - Cnt < First then
               return H.Symbol (Index + (Code - First));
            end if;
            Index := Index + Cnt;
            First := (First + Cnt) * 2;
            Code := Code * 2;
         end loop;
         raise Data_Error;
      end Decode;

      --  Literals and length/distance pairs until the end-of-block symbol.
      procedure Codes (Lencode, Distcode : Huffman) is
         Symbol : Natural;
         Len    : Natural;
         Dist   : Natural;
      begin
         loop
            Symbol := Decode (Lencode);
            if Symbol < 256 then
               if Out_Pos > Output'Last then
                  raise Data_Error;
               end if;
               Output (Out_Pos) := Stream_Element (Symbol);
               Out_Pos := Out_Pos + 1;
            elsif Symbol = 256 then
               exit;
            else
               Symbol := Symbol - 257;
               if Symbol >= 29 then
                  raise Data_Error;
               end if;
               Len := Length_Base (Symbol) + Bits (Length_Extra (Symbol));
               Symbol := Decode (Distcode);
               if Symbol >= 30 then
                  raise Data_Error;
               end if;
               Dist := Distance_Base (Symbol) + Bits (Distance_Extra (Symbol));
               if Stream_Element_Offset (Dist) > Out_Pos - Output'First
                 or else Out_Pos + Stream_Element_Offset (Len) - 1 > Output'Last
               then
                  raise Data_Error;
               end if;
               for K in 1 .. Len loop
                  Output (Out_Pos) := Output (Out_Pos - Stream_Element_Offset (Dist));
                  Out_Pos := Out_Pos + 1;
               end loop;
            end if;
         end loop;
      end Codes;

      --  A block copied as it is.
      procedure Stored is
         Len  : Natural;
         NLen : Natural;
      begin
         Bit_Buf := 0;
         Bit_Cnt := 0;
         if In_Pos + 3 > Input'Last then
            raise Data_Error;
         end if;
         Len := Natural (Input (In_Pos)) + 256 * Natural (Input (In_Pos + 1));
         NLen := Natural (Input (In_Pos + 2)) + 256 * Natural (Input (In_Pos + 3));
         In_Pos := In_Pos + 4;
         if Len + NLen /= 16#FFFF#
           or else In_Pos + Stream_Element_Offset (Len) - 1 > Input'Last
           or else Out_Pos + Stream_Element_Offset (Len) - 1 > Output'Last
         then
            raise Data_Error;
         end if;
         for K in 1 .. Len loop
            Output (Out_Pos) := Input (In_Pos);
            Out_Pos := Out_Pos + 1;
            In_Pos := In_Pos + 1;
         end loop;
      end Stored;

      --  A block that uses the codes fixed by the format.
      procedure Fixed is
         Lengths : Length_Array (0 .. Max_Codes - 1);
         Lencode : Huffman;
         Distcode : Huffman;
         Left    : Integer;
      begin
         for Sym in 0 .. 143 loop
            Lengths (Sym) := 8;
         end loop;
         for Sym in 144 .. 255 loop
            Lengths (Sym) := 9;
         end loop;
         for Sym in 256 .. 279 loop
            Lengths (Sym) := 7;
         end loop;
         for Sym in 280 .. 287 loop
            Lengths (Sym) := 8;
         end loop;
         Build (Lencode, Lengths, Left);
         Build (Distcode, Length_Array'(0 .. 29 => 5), Left);
         Codes (Lencode, Distcode);
      end Fixed;

      --  A block that carries its own codes.
      procedure Dynamic is
         NLen    : constant Natural := Bits (5) + 257;
         NDist   : constant Natural := Bits (5) + 1;
         NCode   : constant Natural := Bits (4) + 4;
         Lengths : Length_Array (0 .. 319) := [others => 0];
         Lencode : Huffman;
         Distcode : Huffman;
         Left    : Integer;
         Index   : Natural := 0;
         Symbol  : Natural;
         Repeat  : Natural;
         Previous : Natural;
      begin
         if NLen > 286 or else NDist > 30 then
            raise Data_Error;
         end if;
         for I in 0 .. NCode - 1 loop
            Lengths (Code_Order (I)) := Bits (3);
         end loop;
         Build (Lencode, Lengths (0 .. 18), Left);
         if Left /= 0 then
            raise Data_Error;
         end if;
         Lengths := [others => 0];
         while Index < NLen + NDist loop
            Symbol := Decode (Lencode);
            if Symbol < 16 then
               Lengths (Index) := Symbol;
               Index := Index + 1;
            else
               Previous := 0;
               if Symbol = 16 then
                  if Index = 0 then
                     raise Data_Error;
                  end if;
                  Previous := Lengths (Index - 1);
                  Repeat := 3 + Bits (2);
               elsif Symbol = 17 then
                  Repeat := 3 + Bits (3);
               else
                  Repeat := 11 + Bits (7);
               end if;
               if Index + Repeat > NLen + NDist then
                  raise Data_Error;
               end if;
               for K in 1 .. Repeat loop
                  Lengths (Index) := Previous;
                  Index := Index + 1;
               end loop;
            end if;
         end loop;
         if Lengths (256) = 0 then
            raise Data_Error;   --  no end-of-block code
         end if;
         Build (Lencode, Lengths (0 .. NLen - 1), Left);
         if Left < 0 or else (Left > 0 and then NLen - Lencode.Count (0) /= 1) then
            raise Data_Error;
         end if;
         Build (Distcode, Lengths (NLen .. NLen + NDist - 1), Left);
         if Left < 0 or else (Left > 0 and then NDist - Distcode.Count (0) /= 1) then
            raise Data_Error;
         end if;
         Codes (Lencode, Distcode);
      end Dynamic;

   begin
      Count := 0;
      Used := 0;
      Ok := False;
      loop
         Last := Bits (1);
         case Bits (2) is
            when 0      => Stored;
            when 1      => Fixed;
            when 2      => Dynamic;
            when others => raise Data_Error;
         end case;
         exit when Last = 1;
      end loop;
      Count := Out_Pos - Output'First;
      Used := In_Pos - Input'First;
      Ok := True;
   exception
      when Data_Error | Constraint_Error =>
         Ok := False;
   end Inflate;

end Yarlib.PNG.Inflate;
