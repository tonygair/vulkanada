--  =====================================================================
--  Vk_Fat.Samplers  --  ergonomic ("fat") tier: texture samplers.
--  =====================================================================
--  A sampler as an RAII self-freeing handle over the proven
--  Vk_Safe_Gen.Safe_Sampler. VkSamplerCreateInfo has 17 fields; the fat tier
--  exposes the three you usually set (the two filters and the wrap mode) and
--  applies sane defaults to the rest -- linear mipmap, no anisotropy, no
--  compare, lod 0..0, opaque-black border, normalized coords. Forged on the
--  Buffer pattern (see Vk_Fat). PROOF BOUNDARY: trusted ergonomic glue
--  (Finalization, SPARK off); safety is the proven safe tier underneath.
--  .ads hand-authored (the moat spec); .adb forged from it.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Samplers is

   type Sampler_Filter       is (Nearest, Linear);
   type Sampler_Address_Mode is (Repeat, Mirrored_Repeat, Clamp_To_Edge);

   --  An ergonomic, self-freeing sampler. Limited: one owner; RAII destroys
   --  the Vulkan handle on scope exit.
   type Sampler is tagged limited private;

   --  Create a sampler on a LIVE device. Address_Mode applies to all three
   --  axes (U/V/W). Defaults give a plain linear texture sampler. On failure
   --  Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Sampler
     (Device       : Vk_Safe.Safe_Device;
      Mag_Filter   : Sampler_Filter       := Linear;
      Min_Filter   : Sampler_Filter       := Linear;
      Address_Mode : Sampler_Address_Mode := Repeat) return Sampler
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (S : Sampler) return Boolean;
   function Last_Status (S : Sampler) return Status;

private

   type Sampler is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Sampler;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (S : in out Sampler);

   function Is_Valid    (S : Sampler) return Boolean is (S.Valid);
   function Last_Status (S : Sampler) return Status  is (S.Stat);

end Vk_Fat.Samplers;
