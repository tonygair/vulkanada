--  =====================================================================
--  Vk_Fat.Command_Pools  --  ergonomic ("fat") tier: command pools.
--  =====================================================================
--  A command pool as an RAII self-freeing handle over the proven
--  Vk_Safe_Gen.Safe_Command_Pool. Forged on the Buffer pattern (see
--  Vk_Fat). PROOF BOUNDARY: trusted ergonomic glue (Finalization, SPARK
--  off); the machine-checked safety is the proven safe tier underneath.
--  .ads hand-authored (the moat spec); .adb forged from it.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Command_Pools is

   --  Pool creation flags as a typed set, not a raw bitmask. Transient =
   --  short-lived buffers; Reset_Command_Buffer = buffers may be reset
   --  individually (not just via a whole-pool reset).
   type Command_Pool_Flag is (Transient, Reset_Command_Buffer);
   type Command_Pool_Flag_Set is array (Command_Pool_Flag) of Boolean with Pack;

   --  An ergonomic, self-freeing command pool. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Command_Pool is tagged limited private;

   --  Create a command pool on a LIVE device, bound to a queue family. On
   --  failure Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Command_Pool
     (Device       : Vk_Safe.Safe_Device;
      Queue_Family : Interfaces.Unsigned_32;
      Flags        : Command_Pool_Flag_Set := (others => False))
      return Command_Pool
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (P : Command_Pool) return Boolean;
   function Last_Status (P : Command_Pool) return Status;

private

   type Command_Pool is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Command_Pool;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (P : in out Command_Pool);

   function Is_Valid    (P : Command_Pool) return Boolean is (P.Valid);
   function Last_Status (P : Command_Pool) return Status  is (P.Stat);

end Vk_Fat.Command_Pools;
