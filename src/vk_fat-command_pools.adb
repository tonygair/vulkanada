--  Body for Vk_Fat.Command_Pools. Forged from the spec, mirroring the Buffer
--  pattern-setter body. Trusted ergonomic glue (SPARK off): it marshals typed
--  Ada -> the raw C create-info and drives the proven safe tier.

pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Command_Pools is

   use type Interfaces.Unsigned_32;

   --  Typed flag set -> the raw Vk 32-bit bitmask. The caller never sees bits.
   function To_Raw_Flags (F : Command_Pool_Flag_Set) return Vk.Command_Pool_Create_Flags_T is
      R : Vk.Command_Pool_Create_Flags_T := 0;
   begin
      if F (Transient)            then R := R or Vk.COMMAND_POOL_CREATE_TRANSIENT_BIT;            end if;
      if F (Reset_Command_Buffer) then R := R or Vk.COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT; end if;
      return R;
   end To_Raw_Flags;

   function Create_Command_Pool
     (Device       : Vk_Safe.Safe_Device;
      Queue_Family : Interfaces.Unsigned_32;
      Flags        : Command_Pool_Flag_Set := (others => False))
      return Command_Pool
   is
      Info : aliased Vk.Command_Pool_Create_Info_T :=
        (s_Type             => Vk.STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO,
         p_Next             => System.Null_Address,
         flags              => To_Raw_Flags (Flags),
         queue_Family_Index => Queue_Family);
      Succeeded : Boolean;
   begin
      return P : Command_Pool do
         P.Dev := Device;
         Vk_Safe_Gen.Create_Command_Pool (Device, Info'Address, P.Handle, Succeeded);
         P.Valid := Succeeded;
         P.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Command_Pool;

   overriding procedure Finalize (P : in out Command_Pool) is
   begin
      if P.Valid then
         Vk_Safe_Gen.Destroy_Command_Pool (P.Dev, P.Handle);
         P.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Command_Pools;
