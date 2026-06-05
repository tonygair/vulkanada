--  =====================================================================
--  Vk_Safe  --  A SPARK-verified safety layer over the raw Vk binding.
--  =====================================================================
--
--  The thin binding (package Vk) is the raw C ABI -- unsafe by nature, all
--  System.Address. This layer adds what no Vulkan binding anywhere has:
--  PROOF of correct API usage. A Safe_Instance cannot be enumerated or
--  destroyed unless it is live, and cannot be touched after it is destroyed
--  -- and these are not runtime checks but PROOF OBLIGATIONS. gnatprove
--  rejects the misuse at build time. That is the moat: a Vulkan you cannot
--  crash by misusing it (ash is `unsafe`; vulkano is safe-but-unproven).
--
--  Pattern: the visible part is SPARK (the verified contract a client must
--  satisfy); the private part and body are the trusted C-interop glue.
--  =====================================================================

with Interfaces;
with System;
with Vk;

package Vk_Safe
  with SPARK_Mode => On
is

   type Safe_Instance is private;

   --  Ghost lifecycle model: is this instance live (created, not destroyed)?
   function Is_Live (S : Safe_Instance) return Boolean with Ghost;

   --  Create an instance; it is live iff Success.
   procedure Create (S : out Safe_Instance; Success : out Boolean)
     with Post => (Success = Is_Live (S));

   --  Count physical devices -- legal only on a live instance.
   procedure Physical_Device_Count
     (S     : Safe_Instance;
      Count : out Interfaces.Unsigned_32)
     with Pre => Is_Live (S);

   --  Destroy -- legal only on a live instance; afterwards it is not live, so
   --  a second Destroy or any later use cannot be proved and will not build.
   procedure Destroy (S : in out Safe_Instance)
     with Pre  => Is_Live (S),
          Post => not Is_Live (S);

   --  --- Safe_Device: a logical device, dependent on a LIVE instance -------

   type Safe_Device is private;

   function Is_Live (D : Safe_Device) return Boolean with Ghost;

   --  Create a device -- legal ONLY from a live instance. Call it on a
   --  destroyed instance and the precondition cannot be proved: it won't build.
   --  This is a verified resource *dependency*, not just a lifecycle.
   procedure Create_Device
     (Instance : Safe_Instance;
      D        : out Safe_Device;
      Success  : out Boolean)
     with Pre  => Is_Live (Instance),
          Post => (Success = Is_Live (D));

   procedure Destroy_Device (D : in out Safe_Device)
     with Pre  => Is_Live (D),
          Post => not Is_Live (D);

   --  Trusted accessor: lets the generated safe layer (Vk_Safe_Gen) reach the
   --  raw device handle. Not ghost; used only inside trusted SPARK-Off glue.
   function Device_Handle (D : Safe_Device) return Vk.Device_T;

private
   pragma SPARK_Mode (Off);  --  raw handle lives here; glue is trusted

   type Safe_Instance is record
      Handle : Vk.Instance_T := System.Null_Address;
      Live   : Boolean := False;
   end record;

   function Is_Live (S : Safe_Instance) return Boolean is (S.Live);

   type Safe_Device is record
      Handle : Vk.Device_T := System.Null_Address;
      Live   : Boolean := False;
   end record;

   function Is_Live (D : Safe_Device) return Boolean is (D.Live);

end Vk_Safe;
