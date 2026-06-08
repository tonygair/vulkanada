pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Pipeline_Layouts is

   use type Interfaces.Unsigned_32;

   function Create_Pipeline_Layout
     (Device      : Vk_Safe.Safe_Device;
      Set_Layouts : Set_Layout_Array) return Pipeline_Layout
   is
      type Raw_Handle_Array is
        array (Set_Layouts'Range) of aliased Vk.Descriptor_Set_Layout_T;

      Raw : aliased Raw_Handle_Array;
   begin
      for I in Set_Layouts'Range loop
         Raw (I) := Vk_Fat.Descriptor_Set_Layouts.Raw_Handle (Set_Layouts (I).all);
      end loop;

      declare
         Info : aliased Vk.Pipeline_Layout_Create_Info_T :=
           (s_Type                    => Vk.STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO,
            p_Next                    => System.Null_Address,
            flags                     => 0,
            set_Layout_Count          => Interfaces.Unsigned_32 (Set_Layouts'Length),
            p_Set_Layouts             =>
              (if Set_Layouts'Length > 0
               then Raw (Raw'First)'Address
               else System.Null_Address),
            push_Constant_Range_Count => 0,
            p_Push_Constant_Ranges    => System.Null_Address);
         Succeeded : Boolean;
      begin
         return P : Pipeline_Layout do
            P.Dev := Device;
            Vk_Safe_Gen.Create_Pipeline_Layout (Device, Info'Address, P.Handle, Succeeded);
            P.Valid := Succeeded;
            P.Stat  := (if Succeeded then Ok else Error);
         end return;
      end;
   end Create_Pipeline_Layout;

   overriding procedure Finalize (P : in out Pipeline_Layout) is
   begin
      if P.Valid then
         Vk_Safe_Gen.Destroy_Pipeline_Layout (P.Dev, P.Handle);
         P.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Pipeline_Layouts;