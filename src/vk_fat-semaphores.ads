--  =====================================================================
--  Vk_Fat.Semaphores  --  ergonomic ("fat") tier: (binary) semaphores.
--  =====================================================================
--  A queue-to-queue synchronization semaphore as an RAII self-freeing
--  handle over the proven Vk_Safe_Gen.Safe_Semaphore. Forged on the Buffer
--  pattern (see Vk_Fat). PROOF BOUNDARY: trusted ergonomic glue
--  (Finalization, SPARK off); safety is the proven safe tier underneath.
--  .ads hand-authored (the moat spec); .adb forged from it.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Semaphores is

   --  An ergonomic, self-freeing semaphore. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Semaphore is tagged limited private;

   --  Create a (binary) semaphore on a LIVE device. On failure
   --  Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Semaphore
     (Device : Vk_Safe.Safe_Device) return Semaphore
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (S : Semaphore) return Boolean;
   function Last_Status (S : Semaphore) return Status;

private

   type Semaphore is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Semaphore;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (S : in out Semaphore);

   function Is_Valid    (S : Semaphore) return Boolean is (S.Valid);
   function Last_Status (S : Semaphore) return Status  is (S.Stat);

end Vk_Fat.Semaphores;
