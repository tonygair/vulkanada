--  Capstone: drive the GENERATED Vk binding (vk.ads, stamped from vk.xml) all
--  the way to the M5 GPU. SUCCESS + a visible device proves the machine-
--  generated binding against real hardware -- closing the loop from
--  "hand-pinned pattern" to "generated and live".

with Ada.Text_IO; use Ada.Text_IO;
with System;
with Interfaces;          use Interfaces;
with Interfaces.C.Strings;
with Vk;

procedure Vk_First_Light_Gen is
   use type Vk.Result_T;

   Portability_Ext : constant Interfaces.C.Strings.chars_ptr :=
      Interfaces.C.Strings.New_String ("VK_KHR_portability_enumeration");
   Ext_Names : aliased constant
      array (0 .. 0) of Interfaces.C.Strings.chars_ptr := (0 => Portability_Ext);

   Info : aliased Vk.Instance_Create_Info_T :=
     (s_Type                     => Vk.STRUCTURE_TYPE_INSTANCE_CREATE_INFO,
      p_Next                     => System.Null_Address,
      flags                      => 1,   --  ENUMERATE_PORTABILITY_BIT_KHR
      p_Application_Info          => System.Null_Address,
      enabled_Layer_Count        => 0,
      pp_Enabled_Layer_Names     => System.Null_Address,
      enabled_Extension_Count    => 1,
      pp_Enabled_Extension_Names => Ext_Names'Address);

   Inst  : aliased Vk.Instance_T := System.Null_Address;
   Count : aliased Interfaces.Unsigned_32 := 0;
   Res   : Vk.Result_T;
begin
   Res := Vk.Create_Instance (Info'Address, System.Null_Address, Inst'Address);
   Put_Line ("vkCreateInstance (generated Vk) ->" & Vk.Result_T'Image (Res));

   if Res = Vk.SUCCESS then
      declare
         ER : constant Vk.Result_T :=
            Vk.Enumerate_Physical_Devices (Inst, Count'Address, System.Null_Address);
      begin
         Put_Line ("FIRST LIGHT via GENERATED binding: physical devices ="
                   & Interfaces.Unsigned_32'Image (Count)
                   & "   (enumerate ->" & Vk.Result_T'Image (ER) & ")");
      end;
      Vk.Destroy_Instance (Inst, System.Null_Address);
      Put_Line ("instance destroyed via generated binding.");
   else
      Put_Line ("(non-SUCCESS)");
   end if;
end Vk_First_Light_Gen;
