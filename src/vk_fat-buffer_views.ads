--  =====================================================================
--  Vk_Fat.Buffer_Views  --  ergonomic ("fat") tier: texel buffer views.
--  =====================================================================
--  A cross-handle subsystem (like Image_Views): a buffer view is a typed
--  window onto a buffer, so Create_Buffer_View takes a fat Vk_Fat.Buffer and
--  reads its underlying VkBuffer through the parent's Raw_Handle escape hatch.
--  RAII self-freeing handle over the proven Vk_Safe_Gen.Safe_Buffer_View.
--  PROOF BOUNDARY: trusted ergonomic glue (Finalization, SPARK off); safety
--  is the proven safe tier underneath. .ads hand-authored; .adb forged via
--  body-fill-bench.
--
--  Lifetime: the source buffer must outlive the view (declare it first).
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk_Safe;
with Vk_Safe_Gen;
with Vk_Fat.Images;   --  reuse the curated Image_Format enum

package Vk_Fat.Buffer_Views is

   --  An ergonomic, self-freeing buffer view. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Buffer_View is tagged limited private;

   --  Create a view of a valid Source buffer on a LIVE device, interpreting
   --  Size bytes from Offset as elements of Format. On failure Last_Status
   --  /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Buffer_View
     (Device : Vk_Safe.Safe_Device;
      Source : Buffer;
      Format : Vk_Fat.Images.Image_Format;
      Offset : Interfaces.Unsigned_64 := 0;
      Size   : Interfaces.Unsigned_64) return Buffer_View
     with Pre => Vk_Safe.Is_Live (Device) and then Is_Valid (Source);

   function Is_Valid    (V : Buffer_View) return Boolean;
   function Last_Status (V : Buffer_View) return Status;

private

   type Buffer_View is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Buffer_View;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (V : in out Buffer_View);

   function Is_Valid    (V : Buffer_View) return Boolean is (V.Valid);
   function Last_Status (V : Buffer_View) return Status  is (V.Stat);

end Vk_Fat.Buffer_Views;
