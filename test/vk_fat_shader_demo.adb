--  Vk_Fat.Shader_Modules witness: a real minimal SPIR-V module created on the
--  GPU through MoltenVK and RAII-freed. The SPIR-V below is glslc of a trivial
--  compute shader ("#version 450; layout(local_size_x=1) in; void main(){}").

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Shader_Modules;

procedure Vk_Fat_Shader_Demo is
   use Vk_Fat.Shader_Modules;
   Code : constant Spirv_Code := (119734787,65536,851979,10,0,131089,1,393227,1,1280527431,1685353262,808793134,0,196622,0,1,327695,5,4,1852399981,0,393232,4,17,1,1,1,196611,2,450,655364,1197427783,1279741775,1885560645,1953718128,1600482425,1701734764,1919509599,1769235301,25974,524292,1197427783,1279741775,1852399429,1685417059,1768185701,1952671090,6649449,262149,4,1852399981,0,262215,9,11,25,131091,2,196641,3,2,262165,6,32,0,262167,7,6,3,262187,6,8,1,393260,7,9,8,8,8,327734,2,4,0,3,131320,5,65789,65592);
   Inst : Vk_Safe.Safe_Instance;
   OK   : Boolean;
begin
   Vk_Safe.Create (Inst, OK);
   Put_Line ("instance: " & (if OK then "live" else "FAILED"));
   if OK then
      declare
         Dev : Vk_Safe.Safe_Device;
         OK2 : Boolean;
      begin
         Vk_Safe.Create_Device (Inst, Dev, OK2);
         Put_Line ("device:   " & (if OK2 then "live" else "FAILED"));
         if OK2 then
            declare
               M : Shader_Module := Create_Shader_Module (Dev, Code);
            begin
               Put_Line ("shader module (" & Code'Length'Image & " SPIR-V words): valid="
                         & Boolean'Image (M.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (M.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys it automatically ...");
            end;
            Put_Line ("shader module destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Shader_Demo;
