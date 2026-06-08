--  =====================================================================
--  Vk_Fat.Pipeline_Layouts  --  ergonomic ("fat") tier: pipeline layouts.
--  =====================================================================
--  A pipeline layout -- the set of descriptor-set layouts (and, later, push-
--  constant ranges) a pipeline draws on -- as an RAII self-freeing handle over
--  the proven Vk_Safe_Gen.Safe_Pipeline_Layout. ARRAY-OF-HANDLES idiom: the
--  caller passes references to its (live, caller-owned) fat descriptor-set
--  layouts; the body reads each one's raw VkDescriptorSetLayout through the
--  Raw_Handle escape hatch and marshals them to the C pSetLayouts[] array.
--
--  PROOF BOUNDARY: trusted ergonomic glue (Finalization + handle-array
--  marshalling, SPARK off); safety is the proven safe tier underneath. .ads
--  hand-authored (the moat spec); .adb forged via body-fill-bench.
--
--  Push-constant ranges are a later extension (count wired to 0 for now).
--  Lifetime: every referenced set layout must outlive the pipeline layout.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Vk;
with Vk_Safe;
with Vk_Safe_Gen;
with Vk_Fat.Descriptor_Set_Layouts;

package Vk_Fat.Pipeline_Layouts is

   --  A list composes the caller's (live, caller-owned) fat descriptor-set
   --  layouts by reference -- they are limited, one owner each. The references
   --  are read only DURING Create_Pipeline_Layout (the raw handles are copied
   --  into the create-info; nothing is retained), so each layout need only
   --  outlive the call. Pass 'Access of a library-level layout, or
   --  'Unchecked_Access of a stack-local one (sound: the call is transient).
   type Set_Layout_Array is
     array (Positive range <>) of not null access constant
       Vk_Fat.Descriptor_Set_Layouts.Descriptor_Set_Layout;

   --  An ergonomic, self-freeing pipeline layout. Limited: one owner.
   type Pipeline_Layout is tagged limited private;

   --  Create a pipeline layout from zero or more descriptor-set layouts on a
   --  LIVE device. An empty array yields a valid no-descriptor layout. On
   --  failure Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Pipeline_Layout
     (Device      : Vk_Safe.Safe_Device;
      Set_Layouts : Set_Layout_Array) return Pipeline_Layout
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (P : Pipeline_Layout) return Boolean;
   function Last_Status (P : Pipeline_Layout) return Status;

   --  Raw handle escape hatch -- the underlying VkPipelineLayout, for
   --  composing into a graphics/compute pipeline's create-info.
   function Raw_Handle (P : Pipeline_Layout) return Vk.Pipeline_Layout_T;

private

   type Pipeline_Layout is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Pipeline_Layout;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (P : in out Pipeline_Layout);

   function Is_Valid    (P : Pipeline_Layout) return Boolean is (P.Valid);
   function Last_Status (P : Pipeline_Layout) return Status  is (P.Stat);

   function Raw_Handle (P : Pipeline_Layout) return Vk.Pipeline_Layout_T is
     (Vk_Safe_Gen.Raw_Handle (P.Handle));

end Vk_Fat.Pipeline_Layouts;
