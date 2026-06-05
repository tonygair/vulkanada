--  Vk_Safe body -- trusted C-interop glue (SPARK_Mode Off). It is the only
--  place that touches the raw Vk binding; the verified contract is in the spec.

with Interfaces;          use Interfaces;
with Interfaces.C.Strings;
with System;

package body Vk_Safe
  with SPARK_Mode => Off
is

   procedure Create (S : out Safe_Instance; Success : out Boolean) is
      use type Vk.Result_T;
      Ext   : constant Interfaces.C.Strings.chars_ptr :=
         Interfaces.C.Strings.New_String ("VK_KHR_portability_enumeration");
      Names : aliased constant
         array (0 .. 0) of Interfaces.C.Strings.chars_ptr := (0 => Ext);
      Info  : aliased Vk.Instance_Create_Info_T :=
        (s_Type                     => Vk.STRUCTURE_TYPE_INSTANCE_CREATE_INFO,
         p_Next                     => System.Null_Address,
         flags                      => 1,   --  ENUMERATE_PORTABILITY_BIT_KHR
         p_Application_Info          => System.Null_Address,
         enabled_Layer_Count        => 0,
         pp_Enabled_Layer_Names     => System.Null_Address,
         enabled_Extension_Count    => 1,
         pp_Enabled_Extension_Names => Names'Address);
      H : aliased Vk.Instance_T := System.Null_Address;
   begin
      if Vk.Create_Instance (Info'Address, System.Null_Address, H'Address) = Vk.SUCCESS then
         S       := (Handle => H, Live => True);
         Success := True;
      else
         S       := (Handle => System.Null_Address, Live => False);
         Success := False;
      end if;
   end Create;

   procedure Physical_Device_Count
     (S : Safe_Instance; Count : out Interfaces.Unsigned_32)
   is
      C      : aliased Interfaces.Unsigned_32 := 0;
      Ignore : Vk.Result_T;
   begin
      Ignore := Vk.Enumerate_Physical_Devices (S.Handle, C'Address, System.Null_Address);
      Count := C;
   end Physical_Device_Count;

   procedure Destroy (S : in out Safe_Instance) is
   begin
      Vk.Destroy_Instance (S.Handle, System.Null_Address);
      S.Handle := System.Null_Address;
      S.Live   := False;
   end Destroy;

   procedure Create_Device
     (Instance : Safe_Instance; D : out Safe_Device; Success : out Boolean)
   is
      use type Vk.Result_T;
      Count    : aliased Interfaces.Unsigned_32 := 1;
      Phys     : aliased Vk.Physical_Device_T := System.Null_Address;
      Priority : aliased Interfaces.C.C_float := 1.0;
      QInfo : aliased Vk.Device_Queue_Create_Info_T :=
        (s_Type             => Vk.STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO,
         p_Next             => System.Null_Address,
         flags              => 0,
         queue_Family_Index => 0,
         queue_Count        => 1,
         p_Queue_Priorities => Priority'Address);
      Dev_Ext   : constant Interfaces.C.Strings.chars_ptr :=
         Interfaces.C.Strings.New_String ("VK_KHR_portability_subset");
      Dev_Names : aliased constant
         array (0 .. 0) of Interfaces.C.Strings.chars_ptr := (0 => Dev_Ext);
      DInfo : aliased Vk.Device_Create_Info_T :=
        (s_Type                     => Vk.STRUCTURE_TYPE_DEVICE_CREATE_INFO,
         p_Next                     => System.Null_Address,
         flags                      => 0,
         queue_Create_Info_Count    => 1,
         p_Queue_Create_Infos       => QInfo'Address,
         enabled_Layer_Count        => 0,
         pp_Enabled_Layer_Names     => System.Null_Address,
         enabled_Extension_Count    => 1,
         pp_Enabled_Extension_Names => Dev_Names'Address,
         p_Enabled_Features         => System.Null_Address);
      H : aliased Vk.Device_T := System.Null_Address;
      R : Vk.Result_T;
   begin
      R := Vk.Enumerate_Physical_Devices (Instance.Handle, Count'Address, Phys'Address);
      if R /= Vk.SUCCESS and then R /= Vk.INCOMPLETE then
         D := (Handle => System.Null_Address, Live => False);
         Success := False;
         return;
      end if;
      if Vk.Create_Device (Phys, DInfo'Address, System.Null_Address, H'Address) = Vk.SUCCESS then
         D       := (Handle => H, Live => True);
         Success := True;
      else
         D       := (Handle => System.Null_Address, Live => False);
         Success := False;
      end if;
   end Create_Device;

   procedure Destroy_Device (D : in out Safe_Device) is
   begin
      Vk.Destroy_Device (D.Handle, System.Null_Address);
      D.Handle := System.Null_Address;
      D.Live   := False;
   end Destroy_Device;

   function Device_Handle (D : Safe_Device) return Vk.Device_T is (D.Handle);

end Vk_Safe;
