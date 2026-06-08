--  Body for Vk_Fat.Semaphores. Forged from the spec via the body-fill
--  pipeline; mirrors the Buffer pattern-setter. Trusted ergonomic glue
--  (SPARK off): it marshals typed Ada -> the raw C create-info and drives
--  the proven safe tier.

pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Semaphores is

   function Create_Semaphore
     (Device : Vk_Safe.Safe_Device) return Semaphore
   is
      Info : aliased Vk.Semaphore_Create_Info_T :=
        (s_Type => Vk.STRUCTURE_TYPE_SEMAPHORE_CREATE_INFO,
         p_Next => System.Null_Address,
         flags  => 0);
      Succeeded : Boolean;
   begin
      return S : Semaphore do
         S.Dev := Device;
         Vk_Safe_Gen.Create_Semaphore (Device, Info'Address, S.Handle, Succeeded);
         S.Valid := Succeeded;
         S.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Semaphore;

   overriding procedure Finalize (S : in out Semaphore) is
   begin
      if S.Valid then
         Vk_Safe_Gen.Destroy_Semaphore (S.Dev, S.Handle);
         S.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Semaphores;
