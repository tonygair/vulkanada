--  =====================================================================
--  Vk_Fat.Descriptor_Pools  --  ergonomic ("fat") tier: descriptor pools.
--  =====================================================================
--  The ARRAY-MARSHALLING pattern-setter: the first fat subsystem whose
--  create call takes an unbounded Ada array (the pool's capacity lines) and
--  marshals it to a C pointer+count for you -- no manual count, no
--  System.Address, no aliased C buffer at the call site. RAII self-freeing
--  handle over the proven Vk_Safe_Gen.Safe_Descriptor_Pool. PROOF BOUNDARY:
--  trusted ergonomic glue (Finalization + the marshalling, SPARK off); the
--  machine-checked safety is the proven safe tier underneath. .ads
--  hand-authored (the moat spec); .adb forged from it.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Descriptor_Pools is

   --  What a pooled descriptor binds (curated common set).
   type Descriptor_Kind is
     (Combined_Image_Sampler, Sampled_Image, Storage_Image,
      Uniform_Buffer, Storage_Buffer);

   --  One capacity line: room for Count descriptors of a given Kind. The body
   --  marshals an array of these into the C VkDescriptorPoolSize[] for you.
   type Pool_Size is record
      Kind  : Descriptor_Kind;
      Count : Interfaces.Unsigned_32;
   end record;
   type Pool_Size_Array is array (Positive range <>) of Pool_Size;

   --  An ergonomic, self-freeing descriptor pool. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Descriptor_Pool is tagged limited private;

   --  Create a descriptor pool on a LIVE device, sized by Sizes (>= 1 entry),
   --  able to hand out Max_Sets sets. Allow_Free => individual sets may be
   --  freed (otherwise only a whole-pool reset). On failure Last_Status /= Ok,
   --  Is_Valid = False, and Finalize is a no-op.
   function Create_Descriptor_Pool
     (Device     : Vk_Safe.Safe_Device;
      Max_Sets   : Interfaces.Unsigned_32;
      Sizes      : Pool_Size_Array;
      Allow_Free : Boolean := False) return Descriptor_Pool
     with Pre => Vk_Safe.Is_Live (Device) and then Sizes'Length > 0;

   function Is_Valid    (P : Descriptor_Pool) return Boolean;
   function Last_Status (P : Descriptor_Pool) return Status;

private

   type Descriptor_Pool is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Descriptor_Pool;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (P : in out Descriptor_Pool);

   function Is_Valid    (P : Descriptor_Pool) return Boolean is (P.Valid);
   function Last_Status (P : Descriptor_Pool) return Status  is (P.Stat);

end Vk_Fat.Descriptor_Pools;
