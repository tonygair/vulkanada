--  =====================================================================
--  Vk_Fat.Query_Pools  --  ergonomic ("fat") tier: query pools.
--  =====================================================================
--  A query pool (occlusion / timestamp / pipeline-statistics) as an RAII
--  self-freeing handle over the proven Vk_Safe_Gen.Safe_Query_Pool. Forged
--  on the Buffer pattern (see Vk_Fat). PROOF BOUNDARY: trusted ergonomic
--  glue (Finalization, SPARK off); safety is the proven safe tier underneath.
--  .ads hand-authored (the moat spec); .adb forged from it via body-fill-bench.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Query_Pools is

   type Query_Kind is (Occlusion, Timestamp, Pipeline_Statistics);

   --  An ergonomic, self-freeing query pool. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Query_Pool is tagged limited private;

   --  Create a query pool of Count queries on a LIVE device. On failure
   --  Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Query_Pool
     (Device : Vk_Safe.Safe_Device;
      Kind   : Query_Kind;
      Count  : Interfaces.Unsigned_32) return Query_Pool
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (Q : Query_Pool) return Boolean;
   function Last_Status (Q : Query_Pool) return Status;

private

   type Query_Pool is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Query_Pool;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (Q : in out Query_Pool);

   function Is_Valid    (Q : Query_Pool) return Boolean is (Q.Valid);
   function Last_Status (Q : Query_Pool) return Status  is (Q.Stat);

end Vk_Fat.Query_Pools;
