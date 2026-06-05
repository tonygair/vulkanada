--  =====================================================================
--  Vk_Ident_Pkg (body)  --  Forged via body-fill; gnatprove --level=2.
--  Buffer-overflow-free name mapper: Vulkan -> Ada identifier.
--  =====================================================================

package body Vk_Ident_Pkg
  with SPARK_Mode => On
is

   function To_Ada_Identifier (Vk : String) return Ada_Identifier is
      Result     : Ada_Identifier;
      Skip_Count : Natural := 0;
   begin
      --  Strip a leading "VK_" (constants) or "Vk" (types). Done by counting
      --  how many leading characters of Vk to ignore, rather than computing
      --  a new start index -- avoids any Vk'First + 3 overflow obligation.
      if Vk'Length >= 3
        and then Vk (Vk'First)     = 'V'
        and then Vk (Vk'First + 1) = 'K'
        and then Vk (Vk'First + 2) = '_'
      then
         Skip_Count := 3;
      elsif Vk'Length >= 2
        and then Vk (Vk'First)     = 'V'
        and then Vk (Vk'First + 1) = 'k'
      then
         Skip_Count := 2;
      end if;

      for I in Vk'Range loop
         pragma Loop_Invariant (Result.Last in 0 .. Max_Length);

         if I - Vk'First >= Skip_Count then
            declare
               C        : constant Character := Vk (I);
               Boundary : Boolean            := False;
            begin
               --  A boundary requires a previous character: only past the
               --  first non-prefix position, and only before an upper-case
               --  letter.
               if I - Vk'First > Skip_Count and then C in 'A' .. 'Z' then
                  declare
                     Prev : constant Character := Vk (I - 1);
                  begin
                     if Prev in 'a' .. 'z' or else Prev in '0' .. '9' then
                        --  lower|Upper or digit|Upper
                        Boundary := True;
                     elsif Prev in 'A' .. 'Z'
                       and then I < Vk'Last
                       and then Vk (I + 1) in 'a' .. 'z'
                     then
                        --  End-of-acronym: Upper|Upper followed by lower,
                        --  e.g. the 'P' in "XMLParser".
                        Boundary := True;
                     end if;
                  end;
               end if;

               --  Guarded append: every write keeps Result.Last in range.
               if Boundary and then Result.Last < Max_Length then
                  Result.Last := Result.Last + 1;
                  Result.Chars (Result.Last) := '_';
               end if;

               if Result.Last < Max_Length then
                  Result.Last := Result.Last + 1;
                  Result.Chars (Result.Last) := C;
               end if;
            end;
         end if;
      end loop;

      return Result;
   end To_Ada_Identifier;

end Vk_Ident_Pkg;
