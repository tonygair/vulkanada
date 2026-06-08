--  =====================================================================
--  Vk_Fat.Images  --  ergonomic ("fat") tier: 2D images.
--  =====================================================================
--  Second subsystem of the fat tier, forged on the Buffer pattern-setter
--  (see Vk_Fat). Same shape: typed parameters, a typed usage set, an RAII
--  self-freeing handle, and the safe tier's "live device" precondition
--  inherited. The handle underneath is Vk_Safe_Gen.Safe_Image -- the
--  PROVEN device-child -- so the safe tier statically rejects operating on
--  a dead device; this tier adds dynamic RAII cleanup over it.
--
--  PROOF BOUNDARY (do not overclaim): the body is trusted ergonomic glue
--  (Finalization is outside SPARK). The machine-checked safety lives one
--  tier down in Vk_Safe / Vk_Safe_Gen. This .ads is the hand-authored moat
--  spec; the .adb is forged from it via the body-fill pipeline.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Images is

   --  ---- Image usage: a typed set (the 8 core usages), not a raw 32-bit
   --  bitmask. The body marshals this to Vk.Image_Usage_Flags_T; the caller
   --  never sees the bit values.
   type Image_Usage is
     (Transfer_Src, Transfer_Dst,
      Sampled, Storage,
      Color_Attachment, Depth_Stencil_Attachment,
      Transient_Attachment, Input_Attachment);
   type Image_Usage_Set is array (Image_Usage) of Boolean with Pack;

   --  ---- Image format: a curated set of common formats. The body maps each
   --  to its Vk.Format_T. Deliberately curated (the ten in everyday use), not
   --  the full ~200-entry VkFormat enum -- full parity is a generator
   --  deliverable, never hand-authored.
   type Image_Format is
     (R8_Unorm,
      R8G8B8A8_Unorm, R8G8B8A8_Srgb,
      B8G8R8A8_Unorm, B8G8R8A8_Srgb,
      R16G16B16A16_Sfloat, R32G32B32A32_Sfloat,
      D16_Unorm, D32_Sfloat, D24_Unorm_S8_Uint);

   --  ---- Image: an ergonomic, self-freeing 2D image ------------------
   --  RAII: destroys its Vulkan handle on scope exit. Limited (cannot be
   --  copied): a handle has exactly one owner.
   type Image is tagged limited private;

   --  Create a 2D image on a LIVE device. The single-mip / single-layer /
   --  one-sample / optimal-tiling / exclusive-sharing / undefined-initial-
   --  layout defaults (the 95% case) are applied in the body. On failure:
   --  Last_Status (Img) /= Ok and Is_Valid (Img) = False, and the object's
   --  Finalize is then a no-op. The precondition is the safe tier's
   --  contract, inherited: a destroyed device cannot even be named here.
   function Create_Image
     (Device        : Vk_Safe.Safe_Device;
      Width, Height : Interfaces.Unsigned_32;
      Format        : Image_Format;
      Usage         : Image_Usage_Set) return Image
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (Img : Image) return Boolean;
   function Last_Status (Img : Image) return Status;

   --  Raw handle escape hatch -- the underlying VkImage, for composing this
   --  image into another object's create-info (e.g. an image view of it).
   function Raw_Handle (Img : Image) return Vk.Image_T;

private

   type Image is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;       --  owner, kept for self-destruction
      Handle : Vk_Safe_Gen.Safe_Image;    --  the proven device-child
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (Img : in out Image);
   --  Destroys the Vulkan image iff Valid (idempotent). Body is forged.

   function Is_Valid    (Img : Image) return Boolean is (Img.Valid);
   function Last_Status (Img : Image) return Status  is (Img.Stat);

   function Raw_Handle (Img : Image) return Vk.Image_T is
     (Vk_Safe_Gen.Raw_Handle (Img.Handle));

end Vk_Fat.Images;
