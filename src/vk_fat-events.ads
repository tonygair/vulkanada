--  =====================================================================
--  Vk_Fat.Events  --  ergonomic ("fat") tier: events.
--  =====================================================================
--  A fine-grained device/host event as an RAII self-freeing handle over the
--  proven Vk_Safe_Gen.Safe_Event. Forged on the Buffer pattern (see
--  Vk_Fat). PROOF BOUNDARY: trusted ergonomic glue (Finalization, SPARK
--  off); safety is the proven safe tier underneath.
--  .ads hand-authored (the moat spec); .adb forged from it.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Events is

   --  An ergonomic, self-freeing event. Limited: one owner; RAII destroys
   --  the Vulkan handle on scope exit.
   type Event is tagged limited private;

   --  Create an event on a LIVE device. On failure Last_Status /= Ok,
   --  Is_Valid = False, and Finalize is a no-op.
   function Create_Event
     (Device : Vk_Safe.Safe_Device) return Event
     with Pre => Vk_Safe.Is_Live (Device);

   function Is_Valid    (E : Event) return Boolean;
   function Last_Status (E : Event) return Status;

private

   type Event is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Event;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (E : in out Event);

   function Is_Valid    (E : Event) return Boolean is (E.Valid);
   function Last_Status (E : Event) return Status  is (E.Stat);

end Vk_Fat.Events;
