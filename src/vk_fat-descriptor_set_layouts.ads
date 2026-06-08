--  =====================================================================
--  Vk_Fat.Descriptor_Set_Layouts  --  ergonomic ("fat") tier.
--  =====================================================================
--  A descriptor-set layout (the shape of a descriptor set) as an RAII
--  self-freeing handle over the proven Vk_Safe_Gen.Safe_Descriptor_Set_Layout.
--  Array-of-structs idiom (like Descriptor_Pools): the caller passes a plain
--  Ada array of bindings and the body marshals it to the C
--  VkDescriptorSetLayoutBinding[] (pointer + count). PROOF BOUNDARY: trusted
--  ergonomic glue (Finalization + marshalling, SPARK off); safety is the
--  proven safe tier underneath. .ads hand-authored; .adb forged via the bench.
--
--  NOTE: Descriptor_Kind is duplicated from Vk_Fat.Descriptor_Pools for now
--  (design debt -- fold both into a shared Vk_Fat.Common later).
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Descriptor_Set_Layouts is

   type Descriptor_Kind is
     (Combined_Image_Sampler, Sampled_Image, Storage_Image,
      Uniform_Buffer, Storage_Buffer);

   --  Which shader stages may read a binding (a typed set, not a raw mask).
   type Shader_Stage is (Vertex, Fragment, Compute);
   type Shader_Stage_Set is array (Shader_Stage) of Boolean with Pack;

   --  One binding: a slot number, what it holds, how many, and which stages
   --  see it. The body marshals an array of these to VkDescriptorSetLayoutBinding[].
   type Binding is record
      Slot   : Interfaces.Unsigned_32;
      Kind   : Descriptor_Kind;
      Count  : Interfaces.Unsigned_32 := 1;
      Stages : Shader_Stage_Set;
   end record;
   type Binding_Array is array (Positive range <>) of Binding;

   --  An ergonomic, self-freeing descriptor-set layout. Limited: one owner.
   type Descriptor_Set_Layout is tagged limited private;

   --  Create a layout from a non-empty array of bindings on a LIVE device.
   --  On failure Last_Status /= Ok, Is_Valid = False, Finalize is a no-op.
   function Create_Descriptor_Set_Layout
     (Device   : Vk_Safe.Safe_Device;
      Bindings : Binding_Array) return Descriptor_Set_Layout
     with Pre => Vk_Safe.Is_Live (Device) and then Bindings'Length > 0;

   function Is_Valid    (L : Descriptor_Set_Layout) return Boolean;
   function Last_Status (L : Descriptor_Set_Layout) return Status;

   --  Raw handle escape hatch -- the underlying VkDescriptorSetLayout, for
   --  composing into a pipeline layout's set-layout array.
   function Raw_Handle (L : Descriptor_Set_Layout) return Vk.Descriptor_Set_Layout_T;

private

   type Descriptor_Set_Layout is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Descriptor_Set_Layout;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (L : in out Descriptor_Set_Layout);

   function Is_Valid    (L : Descriptor_Set_Layout) return Boolean is (L.Valid);
   function Last_Status (L : Descriptor_Set_Layout) return Status  is (L.Stat);

   function Raw_Handle (L : Descriptor_Set_Layout) return Vk.Descriptor_Set_Layout_T is
     (Vk_Safe_Gen.Raw_Handle (L.Handle));

end Vk_Fat.Descriptor_Set_Layouts;
