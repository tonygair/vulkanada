--  =====================================================================
--  Vk_Fat  --  the ergonomic ("fat") tier of the Vulkan-Ada binding.
--  =====================================================================
--  Three tiers, lowest to highest:
--    Vk            -- THIN: the raw C ABI, generated from vk.xml. All
--                     System.Address, hand-built C structs. Unsafe by nature.
--    Vk_Safe(_Gen) -- SAFE: PROVEN live/parent-child discipline. gnatprove
--                     rejects use-after-free / child-from-dead-parent at build.
--    Vk_Fat        -- THIS: VulkAda-INSPIRED ergonomics (RAII) over the proven
--                     base -- its decomposition, not an API clone (doc/vk_fat.md).
--
--  What the fat tier adds, per subsystem:
--    * typed parameters    -- no hand-built C structs, no System.Address
--    * array marshalling   -- Ada arrays <-> C (pointer + count) done for you
--    * RAII handles        -- a resource frees itself when it leaves scope
--    * ergonomic results   -- a Status enum, not a raw VkResult integer
--
--  PROOF BOUNDARY (stated precisely, do not overclaim): the fat tier is
--  trusted ergonomic glue -- it uses Finalization, which is outside SPARK.
--  The machine-checked safety lives one tier down in Vk_Safe. A client that
--  wants compile-time proof uses Vk_Safe directly; a client that wants
--  convenience uses Vk_Fat. The handles are the same underneath, so the two
--  interoperate freely. RAII gives the fat tier *dynamic* leak/UAF safety;
--  the proof gives the safe tier *static* safety. Different guarantees, both
--  real.
--
--  This unit (Buffer) is the PATTERN-SETTER: Image, Command_Pool, Pipeline,
--  Descriptor_Set ... all follow this exact shape, forged one per unit.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat is

   --  Ergonomic outcome -- the VkResult subset we actually act on.
   type Status is
     (Ok,
      Out_Of_Host_Memory,
      Out_Of_Device_Memory,
      Invalid_Argument,
      Error);                       --  any other non-success VkResult

   --  ---- Buffer usage: a typed set, not a raw 32-bit bitmask ----------
   --  The body marshals this to Vk.Buffer_Usage_Flags_T. The caller never
   --  sees the bit values.
   type Buffer_Usage is
     (Transfer_Src, Transfer_Dst,
      Uniform_Texel_Buffer, Storage_Texel_Buffer,
      Uniform_Buffer, Storage_Buffer,
      Index_Buffer, Vertex_Buffer, Indirect_Buffer);
   type Buffer_Usage_Set is array (Buffer_Usage) of Boolean with Pack;

   --  ---- Buffer: an ergonomic, self-freeing buffer -------------------
   --  RAII: when a Buffer leaves scope it destroys its Vulkan handle
   --  automatically -- no leak, no use-after-free at the Ada level.
   --  Limited (cannot be copied): a handle has exactly one owner.
   type Buffer is tagged limited private;

   --  Create a buffer on a LIVE device. The precondition is the safe tier's
   --  contract, inherited: you cannot even name a destroyed device here.
   --  On failure: Last_Status (B) /= Ok and Is_Valid (B) = False, and the
   --  object's Finalize is then a no-op (nothing was allocated).
   function Create_Buffer
     (Device : Vk_Safe.Safe_Device;
      Size   : Interfaces.Unsigned_64;
      Usage  : Buffer_Usage_Set) return Buffer
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (B : Buffer) return Boolean;
   function Last_Status (B : Buffer) return Status;

   --  Raw handle escape hatch -- the underlying VkBuffer, for composing this
   --  buffer into another object's create-info (e.g. a buffer view of it).
   function Raw_Handle (B : Buffer) return Vk.Buffer_T;

private

   type Buffer is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;       --  owner, kept for self-destruction
      Handle : Vk_Safe_Gen.Safe_Buffer;   --  the proven device-child
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (B : in out Buffer);
   --  Destroys the Vulkan buffer iff Valid (idempotent). Body is forged.

   function Is_Valid    (B : Buffer) return Boolean is (B.Valid);
   function Last_Status (B : Buffer) return Status  is (B.Stat);

   function Raw_Handle (B : Buffer) return Vk.Buffer_T is
     (Vk_Safe_Gen.Raw_Handle (B.Handle));

end Vk_Fat;
