pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Pipeline_Caches is

   function Create_Pipeline_Cache
     (Device : Vk_Safe.Safe_Device) return Pipeline_Cache
   is
      Info : aliased Vk.Pipeline_Cache_Create_Info_T :=
        (s_Type            => Vk.STRUCTURE_TYPE_PIPELINE_CACHE_CREATE_INFO,
         p_Next            => System.Null_Address,
         flags             => 0,
         initial_Data_Size => 0,
         p_Initial_Data    => System.Null_Address);
      Succeeded : Boolean;
   begin
      return C : Pipeline_Cache do
         C.Dev := Device;
         Vk_Safe_Gen.Create_Pipeline_Cache (Device, Info'Address, C.Handle, Succeeded);
         C.Valid := Succeeded;
         C.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Pipeline_Cache;

   overriding procedure Finalize (C : in out Pipeline_Cache) is
   begin
      if C.Valid then
         Vk_Safe_Gen.Destroy_Pipeline_Cache (C.Dev, C.Handle);
         C.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Pipeline_Caches;