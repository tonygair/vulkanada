--  =====================================================================
--  Vk_Fat.Framebuffers  --  ergonomic ("fat") tier: framebuffers.
--  =====================================================================
--  A framebuffer -- a render pass bound to a concrete set of image-view
--  attachments at a fixed size -- as an RAII self-freeing handle over the
--  proven Vk_Safe_Gen.Safe_Framebuffer. The CAPSTONE cross-handle subsystem:
--  it composes a fat render pass (by Raw_Handle) AND an ARRAY of fat image
--  views (handle-array marshalling) in one create-info.
--
--  PROOF BOUNDARY: trusted ergonomic glue (Finalization + handle + handle-
--  array marshalling, SPARK off); safety is the proven safe tier underneath.
--  .ads hand-authored (the moat spec); .adb forged via body-fill-bench.
--
--  Lifetime: the render pass and every attachment view must outlive the
--  framebuffer (declare the framebuffer last so it finalizes first).
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk;
with Vk_Safe;
with Vk_Safe_Gen;
with Vk_Fat.Render_Passes;
with Vk_Fat.Image_Views;

package Vk_Fat.Framebuffers is

   --  The attachment list composes the caller's (live, caller-owned) fat image
   --  views by reference -- they are limited, one owner each. The references are
   --  read only DURING Create_Framebuffer (the raw handles are copied into the
   --  create-info; nothing is retained), so each view need only outlive the
   --  call. Pass 'Access of a library-level view, or 'Unchecked_Access of a
   --  stack-local one (sound: the call is transient).
   type View_Array is
     array (Positive range <>) of not null access constant
       Vk_Fat.Image_Views.Image_View;

   --  An ergonomic, self-freeing framebuffer. Limited: one owner.
   type Framebuffer is tagged limited private;

   --  Create a framebuffer for Pass from a non-empty list of attachment views
   --  and the render area (Width x Height, Layers deep) on a LIVE device. The
   --  attachments must match the render pass. On failure Last_Status /= Ok,
   --  Is_Valid = False, and Finalize is a no-op.
   function Create_Framebuffer
     (Device        : Vk_Safe.Safe_Device;
      Pass          : Vk_Fat.Render_Passes.Render_Pass;
      Attachments   : View_Array;
      Width, Height : Interfaces.Unsigned_32;
      Layers        : Interfaces.Unsigned_32 := 1) return Framebuffer
     with Pre => Vk_Safe.Is_Live (Device)
                 and then Vk_Fat.Render_Passes.Is_Valid (Pass)
                 and then Attachments'Length > 0;

   function Is_Valid    (F : Framebuffer) return Boolean;
   function Last_Status (F : Framebuffer) return Status;

   --  Raw handle escape hatch -- the underlying VkFramebuffer, for use in a
   --  render-pass begin-info at draw time.
   function Raw_Handle (F : Framebuffer) return Vk.Framebuffer_T;

private

   type Framebuffer is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Framebuffer;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (F : in out Framebuffer);

   function Is_Valid    (F : Framebuffer) return Boolean is (F.Valid);
   function Last_Status (F : Framebuffer) return Status  is (F.Stat);

   function Raw_Handle (F : Framebuffer) return Vk.Framebuffer_T is
     (Vk_Safe_Gen.Raw_Handle (F.Handle));

end Vk_Fat.Framebuffers;
