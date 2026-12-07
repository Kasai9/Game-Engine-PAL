package body Yarlib.Batch with SPARK_Mode is

   -----------
   -- Reset --
   -----------

   procedure Reset (B : in out Batch) is
   begin
      B.Vertex_Count := 0;
      B.Call_Count := 0;
   end Reset;

   ---------------
   -- Push_Quad --
   ---------------

   --  The algorithm is in the spec header.

   procedure Push_Quad
     (B : in out Batch; Tex : Texture_Id; P, UV : Quad_Corners; C : Color; Ok : out Boolean)
   is
      --  Two triangles, P1 P2 P3 and P1 P3 P4, so both wind the same way.
      Order : constant array (Vertex_Index range 1 .. 6) of Positive range 1 .. 4 :=
        [1, 2, 3, 1, 3, 4];

      New_Call : constant Boolean :=
        B.Call_Count = 0 or else B.Calls (B.Call_Count).Tex /= Tex;
   begin
      --  Check both limits before changing anything: a refused quad leaves
      --  the batch exactly as it was.
      if B.Vertex_Count > Max_Vertices - 6
        or else (New_Call and then B.Call_Count = Max_Calls)
      then
         Ok := False;
         return;
      end if;

      if New_Call then
         B.Call_Count := B.Call_Count + 1;
         B.Calls (B.Call_Count) := (Tex => Tex, First => B.Vertex_Count + 1, Count => 0);
      end if;

      for I in Vertex_Index range 1 .. 6 loop
         B.Vertices (B.Vertex_Count + I) :=
           (X => P (Order (I)).X, Y => P (Order (I)).Y,
            U => UV (Order (I)).X, V => UV (Order (I)).Y,
            C => C);
      end loop;

      B.Vertex_Count := B.Vertex_Count + 6;
      B.Calls (B.Call_Count).Count := B.Calls (B.Call_Count).Count + 6;
      Ok := True;
   end Push_Quad;

end Yarlib.Batch;
