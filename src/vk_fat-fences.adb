--  Body for Vk_Fat.Fences. Forged from the Buffer pattern (see Vk_Fat body):
--  trusted ergonomic glue (SPARK off) that marshals the typed Signaled flag
--  into the raw Vk create-info and drives the proven safe tier.

pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Fences is

   function Create_Fence
     (Device   : Vk_Safe.Safe_Device;
      Signaled : Boolean := False) return Fence
   is
      Info : aliased Vk.Fence_Create_Info_T :=
        (s_Type => Vk.STRUCTURE_TYPE_FENCE_CREATE_INFO,
         p_Next => System.Null_Address,
         flags  => (if Signaled then Vk.FENCE_CREATE_SIGNALED_BIT else 0));
      Succeeded : Boolean;
   begin
      return F : Fence do
         F.Dev := Device;
         Vk_Safe_Gen.Create_Fence (Device, Info'Address, F.Handle, Succeeded);
         F.Valid := Succeeded;
         F.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Fence;

   overriding procedure Finalize (F : in out Fence) is
   begin
      if F.Valid then
         Vk_Safe_Gen.Destroy_Fence (F.Dev, F.Handle);
         F.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Fences;