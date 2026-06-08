--  =====================================================================
--  Vk_Fat.Fences  --  ergonomic ("fat") tier: fences.
--  =====================================================================
--  A device-host synchronization fence as an RAII self-freeing handle over
--  the proven Vk_Safe_Gen.Safe_Fence. Forged on the Buffer pattern (see
--  Vk_Fat). PROOF BOUNDARY: trusted ergonomic glue (Finalization, SPARK
--  off); the machine-checked safety is the proven safe tier underneath.
--  .ads hand-authored (the moat spec); .adb forged from it.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Fences is

   --  An ergonomic, self-freeing fence. Limited: one owner; RAII destroys
   --  the Vulkan handle on scope exit.
   type Fence is tagged limited private;

   --  Create a fence on a LIVE device. Signaled => it starts already in the
   --  signaled state (the common "first frame already done" idiom). On
   --  failure Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Fence
     (Device   : Vk_Safe.Safe_Device;
      Signaled : Boolean := False) return Fence
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (F : Fence) return Boolean;
   function Last_Status (F : Fence) return Status;

private

   type Fence is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Fence;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (F : in out Fence);

   function Is_Valid    (F : Fence) return Boolean is (F.Valid);
   function Last_Status (F : Fence) return Status  is (F.Stat);

end Vk_Fat.Fences;
