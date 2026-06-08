pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Descriptor_Pools is

   use type Interfaces.Unsigned_32;

   function To_Raw_Type (K : Descriptor_Kind) return Vk.Descriptor_Type_T is
   begin
      case K is
         when Combined_Image_Sampler => return Vk.DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER;
         when Sampled_Image          => return Vk.DESCRIPTOR_TYPE_SAMPLED_IMAGE;
         when Storage_Image          => return Vk.DESCRIPTOR_TYPE_STORAGE_IMAGE;
         when Uniform_Buffer         => return Vk.DESCRIPTOR_TYPE_UNIFORM_BUFFER;
         when Storage_Buffer         => return Vk.DESCRIPTOR_TYPE_STORAGE_BUFFER;
      end case;
   end To_Raw_Type;

   function Create_Descriptor_Pool
     (Device     : Vk_Safe.Safe_Device;
      Max_Sets   : Interfaces.Unsigned_32;
      Sizes      : Pool_Size_Array;
      Allow_Free : Boolean := False) return Descriptor_Pool
   is
      Raw_Sizes : array (1 .. Sizes'Length) of aliased Vk.Descriptor_Pool_Size_T;
      Flags     : Interfaces.Unsigned_32 := 0;
      Info      : aliased Vk.Descriptor_Pool_Create_Info_T;
      Succeeded : Boolean;
   begin
      for I in Sizes'Range loop
         declare
            Dst : constant Positive := I - Sizes'First + 1;
         begin
            Raw_Sizes (Dst) :=
              (type_F           => To_Raw_Type (Sizes (I).Kind),
               descriptor_Count => Sizes (I).Count);
         end;
      end loop;

      if Allow_Free then
         Flags := Vk.DESCRIPTOR_POOL_CREATE_FREE_DESCRIPTOR_SET_BIT;
      end if;

      Info :=
        (s_Type           => Vk.STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO,
         p_Next           => System.Null_Address,
         flags            => Flags,
         max_Sets         => Max_Sets,
         pool_Size_Count  => Interfaces.Unsigned_32 (Sizes'Length),
         p_Pool_Sizes     => Raw_Sizes (1)'Address);

      return P : Descriptor_Pool do
         P.Dev := Device;
         Vk_Safe_Gen.Create_Descriptor_Pool (Device, Info'Address, P.Handle, Succeeded);
         P.Valid := Succeeded;
         P.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Descriptor_Pool;

   overriding procedure Finalize (P : in out Descriptor_Pool) is
   begin
      if P.Valid then
         Vk_Safe_Gen.Destroy_Descriptor_Pool (P.Dev, P.Handle);
         P.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Descriptor_Pools;