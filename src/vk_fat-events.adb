--  Body for Vk_Fat.Events. Forged from the Buffer pattern-setter; trusted
--  ergonomic glue (SPARK off) that marshals the typed Ada create-info into
--  the raw C struct and drives the proven safe tier underneath.

pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Events is

   function Create_Event
     (Device : Vk_Safe.Safe_Device) return Event
   is
      Info : aliased Vk.Event_Create_Info_T :=
        (s_Type => Vk.STRUCTURE_TYPE_EVENT_CREATE_INFO,
         p_Next => System.Null_Address,
         flags  => 0);
      Succeeded : Boolean;
   begin
      return E : Event do
         E.Dev := Device;
         Vk_Safe_Gen.Create_Event (Device, Info'Address, E.Handle, Succeeded);
         E.Valid := Succeeded;
         E.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Event;

   overriding procedure Finalize (E : in out Event) is
   begin
      if E.Valid then
         Vk_Safe_Gen.Destroy_Event (E.Dev, E.Handle);
         E.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Events;
