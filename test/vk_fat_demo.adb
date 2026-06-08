--  Vk_Fat runtime witness: the ergonomic ("fat") tier driven all the way to
--  the GPU through MoltenVK. Contrast with the thin tier, where the caller
--  hand-builds a Buffer_Create_Info_T, fills s_Type/p_Next, ORs raw usage
--  bits and passes System.Address. Here it is one typed call -- and the
--  buffer frees itself when it leaves scope (RAII), no explicit destroy.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;

procedure Vk_Fat_Demo is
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
               --  One ergonomic call: typed size + a typed usage set. No C
               --  struct, no s_Type, no raw bitmask, no System.Address.
               Vertices : Vk_Fat.Buffer :=
                 Vk_Fat.Create_Buffer
                   (Device => Dev,
                    Size   => 1024,
                    Usage  => (Vk_Fat.Vertex_Buffer => True,
                               Vk_Fat.Transfer_Dst  => True,
                               others               => False));
            begin
               Put_Line ("fat buffer (1024 B, vertex|transfer_dst): valid="
                         & Boolean'Image (Vertices.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Vertices.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys it automatically ...");
            end;   --  <-- Vertices.Finalize runs HERE: no explicit DestroyBuffer.
            Put_Line ("buffer destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Demo;
