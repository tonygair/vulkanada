--  =====================================================================
--  Vk_Fat.Image_Views  --  ergonomic ("fat") tier: image views.
--  =====================================================================
--  The FIRST cross-handle subsystem: an image view is a view *of an image*,
--  so Create_Image_View takes another fat object (a Vk_Fat.Images.Image) and
--  reads its underlying VkImage through the safe layer's Raw_Handle escape
--  hatch to fill the view's create-info. RAII self-freeing handle over the
--  proven Vk_Safe_Gen.Safe_Image_View. PROOF BOUNDARY: trusted ergonomic glue
--  (Finalization + handle composition, SPARK off); safety is the proven safe
--  tier underneath. .ads hand-authored (the moat spec); .adb forged from it.
--
--  Lifetime: the source image must outlive the view -- declare the image
--  first so its Finalize runs *after* the view's (reverse declaration order).
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Vk;
with Vk_Safe;
with Vk_Safe_Gen;
with Vk_Fat.Images;

package Vk_Fat.Image_Views is

   --  An ergonomic, self-freeing 2D image view. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Image_View is tagged limited private;

   --  Create a 2D view of a valid Source image on a LIVE device. The view
   --  format is given (usually the image's own); the aspect (colour vs depth)
   --  is derived from it; identity swizzle, a single mip and layer. On failure
   --  Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Image_View
     (Device : Vk_Safe.Safe_Device;
      Source : Vk_Fat.Images.Image;
      Format : Vk_Fat.Images.Image_Format) return Image_View
     with Pre => Vk_Safe.Is_Live (Device)
                 and then Vk_Fat.Images.Is_Valid (Source);

   function Is_Valid    (V : Image_View) return Boolean;
   function Last_Status (V : Image_View) return Status;

   --  Raw handle escape hatch -- the underlying VkImageView, for composing
   --  into a framebuffer's attachment array.
   function Raw_Handle (V : Image_View) return Vk.Image_View_T;

private

   type Image_View is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Image_View;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (V : in out Image_View);

   function Is_Valid    (V : Image_View) return Boolean is (V.Valid);
   function Last_Status (V : Image_View) return Status  is (V.Stat);

   function Raw_Handle (V : Image_View) return Vk.Image_View_T is
     (Vk_Safe_Gen.Raw_Handle (V.Handle));

end Vk_Fat.Image_Views;
