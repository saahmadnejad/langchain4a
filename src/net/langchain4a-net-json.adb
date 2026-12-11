--  JSON extraction utilities for parsing JSON response bodies.

with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;

package body Langchain4a.Net.JSON is

   use Ada.Strings.Unbounded;

   -----------------
   -- Find_Key --
   -----------------

   function Find_Key (JSON, Key : String) return Natural is
      Search : constant String := '"' & Key & '"' & ":";
      Pos    : Natural := Ada.Strings.Fixed.Index (JSON, Search);
   begin
      while Pos > 0 loop
         --  Ensure the key is properly bounded: it must not be part of
         --  a longer identifier (e.g. "my_content").  In valid JSON a key
         --  is preceded by '{', '[' or ',', never by a letter.
         if Pos = 1 or else JSON (Pos - 1) in '{' | '[' | ',' | ' ' | ASCII.HT | ASCII.LF | ASCII.CR then
            return Pos + Search'Length;
         end if;
         Pos := Ada.Strings.Fixed.Index (JSON, Search, Pos + 1);
      end loop;
      return 0;
   end Find_Key;

   -------------------
   -- Skip_To_Value --
   -------------------

   function Skip_To_Value (JSON, Key : String) return Natural is
      Pos : Natural := Find_Key (JSON, Key);
   begin
      if Pos = 0 then
         return 0;
      end if;

      while Pos <= JSON'Last
        and then JSON (Pos) in ' ' | ASCII.HT | ASCII.LF | ASCII.CR
      loop
         Pos := Pos + 1;
      end loop;

      return (if Pos <= JSON'Last then Pos else 0);
   end Skip_To_Value;

   ------------------------
   -- Extract_Json_String --
   ------------------------

   function Extract_Json_String (JSON, Key : String) return String is
      Value_Pos : constant Natural := Find_Key (JSON, Key);
   begin
      if Value_Pos = 0 or else Value_Pos > JSON'Last then
         return "";
      end if;

      declare
         Rest_Str : constant String := JSON (Value_Pos .. JSON'Last);
         Rest     : String (1 .. Rest_Str'Length);
         S_Pos    : Natural := 1;
      begin
         Rest := Rest_Str;

         while S_Pos <= Rest'Length
           and then Rest (S_Pos) in ' ' | ASCII.HT | ASCII.LF | ASCII.CR
         loop
            S_Pos := S_Pos + 1;
         end loop;

         if S_Pos > Rest'Length or else Rest (S_Pos) /= '"' then
            return "";
         end if;

         S_Pos := S_Pos + 1;
         declare
            Result  : Unbounded_String;
            Escaped : Boolean := False;
         begin
            while S_Pos <= Rest'Length loop
               if Escaped then
                  case Rest (S_Pos) is
                     when '"'  => Append (Result, '"');
                     when '\' => Append (Result, '\');
                     when '/'  => Append (Result, '/');
                     when 'n'  => Append (Result, ASCII.LF);
                     when 't'  => Append (Result, ASCII.HT);
                     when 'r'  => Append (Result, ASCII.CR);
                     when others => Append (Result, Rest (S_Pos));
                  end case;
                  Escaped := False;
               elsif Rest (S_Pos) = '\' then
                  Escaped := True;
               elsif Rest (S_Pos) = '"' then
                  exit;
               else
                  Append (Result, Rest (S_Pos));
               end if;
               S_Pos := S_Pos + 1;
            end loop;
            return To_String (Result);
         end;
      end;
   end Extract_Json_String;

   -------------------------
   -- Extract_Json_Integer --
   -------------------------

   function Extract_Json_Integer (JSON, Key : String) return Natural is
      Value_Pos : constant Natural := Find_Key (JSON, Key);
   begin
      if Value_Pos = 0 or else Value_Pos > JSON'Last then
         return 0;
      end if;

      declare
         Rest_Str : constant String := JSON (Value_Pos .. JSON'Last);
         Rest     : String (1 .. Rest_Str'Length);
         S_Pos    : Natural := 1;
      begin
         Rest := Rest_Str;

         while S_Pos <= Rest'Length
           and then Rest (S_Pos) in ' ' | ASCII.HT | ASCII.LF | ASCII.CR
         loop
            S_Pos := S_Pos + 1;
         end loop;

         if S_Pos > Rest'Length then
            return 0;
         end if;

         declare
            Num_Start : constant Natural := S_Pos;
            Num_End   : Natural := S_Pos;
         begin
            while Num_End <= Rest'Length
              and then Rest (Num_End) in '0' .. '9'
            loop
               Num_End := Num_End + 1;
            end loop;
            Num_End := Num_End - 1;

            if Num_End >= Num_Start then
               return Natural (Integer'Value (Rest (Num_Start .. Num_End)));
            else
               return 0;
            end if;
         end;
      end;
   end Extract_Json_Integer;

   ------------------------
   -- Extract_Json_Float --
   ------------------------

   function Extract_Json_Float
     (JSON    : String;
      Key     : String;
      Default : Float := 0.0) return Float
   is
      S_Pos : constant Natural := Skip_To_Value (JSON, Key);
   begin
      if S_Pos = 0 then
         return Default;
      end if;

      declare
         Num_Start : constant Natural := S_Pos;
         Num_End   : Natural := S_Pos;
      begin
         if JSON (Num_End) in '-' | '+' then
            Num_End := Num_End + 1;
         end if;

         while Num_End <= JSON'Last
           and then (JSON (Num_End) in '0' .. '9' | '.' | 'e' | 'E'
                     or else (JSON (Num_End) in '+' | '-'
                              and then Num_End > Num_Start
                              and then JSON (Num_End - 1) in 'e' | 'E'))
         loop
            Num_End := Num_End + 1;
         end loop;
         Num_End := Num_End - 1;

         if Num_End < Num_Start then
            return Default;
         end if;

         declare
            Raw       : constant String := JSON (Num_Start .. Num_End);
            Has_Digit : Boolean := False;
            Dot_Pos   : constant Natural := Ada.Strings.Fixed.Index (Raw, ".");
            Exp_Lower : constant Natural := Ada.Strings.Fixed.Index (Raw, "e");
            Exp_Upper : constant Natural := Ada.Strings.Fixed.Index (Raw, "E");
            Exp_Pos   : constant Natural :=
              (if Exp_Lower > 0 then Exp_Lower else Exp_Upper);
            Norm      : Unbounded_String;
         begin
            for C of Raw loop
               exit when C in 'e' | 'E';
               if C in '0' .. '9' then
                  Has_Digit := True;
                  exit;
               end if;
            end loop;

            if not Has_Digit then
               return Default;
            end if;

            --  Ada Float'Value requires digits on both sides of '.'.
            if Dot_Pos = 0 then
               if Exp_Pos > 0 then
                  Append (Norm, Raw (Raw'First .. Exp_Pos - 1));
                  Append (Norm, ".0");
                  Append (Norm, Raw (Exp_Pos .. Raw'Last));
               else
                  Append (Norm, Raw);
                  Append (Norm, ".0");
               end if;
            else
               if Dot_Pos = Raw'First
                 or else (Dot_Pos = Raw'First + 1 and then Raw (Raw'First) in '-' | '+')
               then
                  Append (Norm, Raw (Raw'First .. Dot_Pos - 1));
                  Append (Norm, "0");
               else
                  Append (Norm, Raw (Raw'First .. Dot_Pos - 1));
               end if;

               Append (Norm, ".");
               if Dot_Pos = Raw'Last or else Raw (Dot_Pos + 1) in 'e' | 'E' then
                  Append (Norm, "0");
               end if;
               if Dot_Pos < Raw'Last then
                  Append (Norm, Raw (Dot_Pos + 1 .. Raw'Last));
               end if;
            end if;

            return Float'Value (To_String (Norm));
         exception
            when Constraint_Error =>
               return Default;
         end;
      end;
   end Extract_Json_Float;

   -------------------------
   -- Extract_Json_Object --
   -------------------------

   function Extract_Json_Object (JSON, Key : String) return String is
      S_Pos : Natural := Skip_To_Value (JSON, Key);
   begin
      if S_Pos = 0 or else JSON (S_Pos) /= '{' then
         return "";
      end if;

      declare
         Obj_Start : constant Natural := S_Pos;
         Depth     : Natural := 0;
         In_String : Boolean := False;
         Escaped   : Boolean := False;
      begin
         while S_Pos <= JSON'Last loop
            if In_String then
               if Escaped then
                  Escaped := False;
               elsif JSON (S_Pos) = '\' then
                  Escaped := True;
               elsif JSON (S_Pos) = '"' then
                  In_String := False;
               end if;
            else
               if JSON (S_Pos) = '"' then
                  In_String := True;
               elsif JSON (S_Pos) = '{' then
                  Depth := Depth + 1;
               elsif JSON (S_Pos) = '}' then
                  Depth := Depth - 1;
                  if Depth = 0 then
                     return JSON (Obj_Start .. S_Pos);
                  end if;
               end if;
            end if;
            S_Pos := S_Pos + 1;
         end loop;
         return "";
      end;
   end Extract_Json_Object;

   ------------------------
   -- Escape_Json_String --
   ------------------------

   function Escape_Json_String (S : String) return String is
      Hex_Digits : constant String := "0123456789abcdef";
      Result     : Unbounded_String;
   begin
      for C of S loop
         case C is
            when '"'      => Append (Result, "\""");
            when '\'      => Append (Result, "\\");
            when ASCII.LF => Append (Result, "\n");
            when ASCII.CR => Append (Result, "\r");
            when ASCII.HT => Append (Result, "\t");
            when others   =>
               declare
                  Code : constant Natural := Character'Pos (C);
               begin
                  if Code < 32 then
                     Append (Result, "\u00");
                     Append (Result, Hex_Digits (Hex_Digits'First + Code / 16));
                     Append (Result, Hex_Digits (Hex_Digits'First + Code mod 16));
                  else
                     Append (Result, C);
                  end if;
               end;
         end case;
      end loop;
      return To_String (Result);
   end Escape_Json_String;

end Langchain4a.Net.JSON;
