--  Body for Vk_Fat.Descriptor_Pools. ARRAY-MARSHALLING pattern-setter: takes
--  an unbounded Ada Pool_Size_Array and marshals it to the raw C
--  VkDescriptorPoolSize[] (pointer+count) for the proven safe tier. Trusted
--  ergonomic glue (SPARK off); the machine-checked safety lives beneath in
--  Vk_Safe_Gen.

pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Descriptor_Pools is

   use type Interfaces.Unsigned_32;

   --  Typed Descriptor_Kind -> the raw Vk descriptor-type enum. The caller
   --  never sees the C tag.
   function To_Raw_Kind (K : Descriptor_Kind) return Vk.Descriptor_Type_T is
     (case K is
         when Combined_Image_Sampler => Vk.DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER,
         when Sampled_Image          => Vk.DESCRIPTOR_TYPE_SAMPLED_IMAGE,
         when Storage_Image          => Vk.DESCRIPTOR_TYPE_STORAGE_IMAGE,
         when Uniform_Buffer         => Vk.DESCRIPTOR_TYPE_UNIFORM_BUFFER,
         when Storage_Buffer         => Vk.DESCRIPTOR_TYPE_STORAGE_BUFFER);

   function Create_Descriptor_Pool
     (Device     : Vk_Safe.Safe_Device;
      Max_Sets   : Interfaces.Unsigned_32;
      Sizes      : Pool_Size_Array;
      Allow_Free : Boolean := False) return Descriptor_Pool
   is
      C_Sizes   : array (Sizes'Range) of Vk.Descriptor_Pool_Size_T;
      Succeeded : Boolean;
   begin
      for I in Sizes'Range loop
         C_Sizes (I) := (type_F           => To_Raw_Kind (Sizes (I).Kind),
                         descriptor_Count => Sizes (I).Count);
      end loop;

      declare
         Info : aliased Vk.Descriptor_Pool_Create_Info_T :=
           (s_Type          => Vk.STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO,
            p_Next          => System.Null_Address,
            flags           => (if Allow_Free
                                then Vk.DESCRIPTOR_POOL_CREATE_FREE_DESCRIPTOR_SET_BIT
                                else 0),
            max_Sets        => Max_Sets,
            pool_Size_Count => Interfaces.Unsigned_32 (Sizes'Length),
            p_Pool_Sizes    => C_Sizes'Address);
      begin
         return P : Descriptor_Pool do
            P.Dev := Device;
            Vk_Safe_Gen.Create_Descriptor_Pool (Device, Info'Address, P.Handle, Succeeded);
            P.Valid := Succeeded;
            P.Stat  := (if Succeeded then Ok else Error);
         end return;
      end;
   end Create_Descriptor_Pool;

   overriding procedure Finalize (P : in out Descriptor_Pool) is
   begin
      if P.Valid then
         Vk_Safe_Gen.Destroy_Descriptor_Pool (P.Dev, P.Handle);
         P.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Descriptor_Pools;
