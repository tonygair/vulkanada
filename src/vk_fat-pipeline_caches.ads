--  =====================================================================
--  Vk_Fat.Pipeline_Caches  --  ergonomic ("fat") tier: pipeline caches.
--  =====================================================================
--  A pipeline cache as an RAII self-freeing handle over the proven
--  Vk_Safe_Gen.Safe_Pipeline_Cache. This tier creates an EMPTY cache (no
--  initial data); persisting/loading cache blobs is a later addition. Forged
--  on the Buffer pattern (see Vk_Fat). PROOF BOUNDARY: trusted ergonomic
--  glue (Finalization, SPARK off); safety is the proven safe tier underneath.
--  .ads hand-authored (the moat spec); .adb forged from it via body-fill-bench.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Pipeline_Caches is

   --  An ergonomic, self-freeing pipeline cache. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Pipeline_Cache is tagged limited private;

   --  Create an empty pipeline cache on a LIVE device. On failure
   --  Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Pipeline_Cache
     (Device : Vk_Safe.Safe_Device) return Pipeline_Cache
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (C : Pipeline_Cache) return Boolean;
   function Last_Status (C : Pipeline_Cache) return Status;

private

   type Pipeline_Cache is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Pipeline_Cache;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (C : in out Pipeline_Cache);

   function Is_Valid    (C : Pipeline_Cache) return Boolean is (C.Valid);
   function Last_Status (C : Pipeline_Cache) return Status  is (C.Stat);

end Vk_Fat.Pipeline_Caches;
