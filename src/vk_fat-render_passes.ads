--  =====================================================================
--  Vk_Fat.Render_Passes  --  ergonomic ("fat") tier: render passes.
--  =====================================================================
--  A single-subpass render pass as an RAII self-freeing handle over the
--  proven Vk_Safe_Gen.Safe_Render_Pass. The caller lists attachments (each
--  tagged Color or Depth, with load/store ops); the body wires ONE subpass --
--  every Color attachment becomes a colour target, an optional single Depth
--  attachment the depth-stencil target -- with implicit dependencies. Multi-
--  subpass / input / resolve attachments are a later extension.
--
--  PROOF BOUNDARY: trusted ergonomic glue (Finalization + the three-array
--  marshalling, SPARK off); safety is the proven safe tier underneath. .ads
--  hand-authored (the moat spec); .adb forged via body-fill-bench.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk;
with Vk_Safe;
with Vk_Safe_Gen;
with Vk_Fat.Images;   --  the curated Image_Format enum

package Vk_Fat.Render_Passes is

   type Attachment_Kind is (Color, Depth);
   type Load_Op         is (Clear, Load, Dont_Care);
   type Store_Op        is (Store, Dont_Care);

   --  One attachment: a format, whether it's a colour or depth target, and
   --  what happens to it at the start (Load) and end (Store) of the pass.
   type Attachment is record
      Format : Vk_Fat.Images.Image_Format;
      Kind   : Attachment_Kind;
      Load   : Load_Op;
      Store  : Store_Op;
   end record;
   type Attachment_Array is array (Positive range <>) of Attachment;

   --  An ergonomic, self-freeing render pass. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Render_Pass is tagged limited private;

   --  Create a single-subpass render pass from a non-empty attachment list on
   --  a LIVE device. On failure Last_Status /= Ok, Is_Valid = False, and
   --  Finalize is a no-op.
   function Create_Render_Pass
     (Device      : Vk_Safe.Safe_Device;
      Attachments : Attachment_Array) return Render_Pass
     with Pre => Vk_Safe.Is_Live (Device) and then Attachments'Length > 0;

   function Is_Valid    (R : Render_Pass) return Boolean;
   function Last_Status (R : Render_Pass) return Status;

   --  Raw handle escape hatch -- the underlying VkRenderPass, for composing
   --  into a framebuffer's create-info.
   function Raw_Handle (R : Render_Pass) return Vk.Render_Pass_T;

private

   type Render_Pass is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Render_Pass;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (R : in out Render_Pass);

   function Is_Valid    (R : Render_Pass) return Boolean is (R.Valid);
   function Last_Status (R : Render_Pass) return Status  is (R.Stat);

   function Raw_Handle (R : Render_Pass) return Vk.Render_Pass_T is
     (Vk_Safe_Gen.Raw_Handle (R.Handle));

end Vk_Fat.Render_Passes;
