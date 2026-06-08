--  Vk_Fat.Pipeline_Layouts witness: a pipeline layout over ONE descriptor-set
--  layout (a uniform buffer at binding 0, vertex stage), created on the GPU
--  through MoltenVK and RAII-freed. Exercises the array-of-handles marshalling
--  -- the set layout's raw VkDescriptorSetLayout read back via Raw_Handle.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Descriptor_Set_Layouts;
with Vk_Fat.Pipeline_Layouts;

procedure Vk_Fat_Pipelinelayout_Demo is
   use Vk_Fat.Descriptor_Set_Layouts;
   use Vk_Fat.Pipeline_Layouts;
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
               DSL : aliased Descriptor_Set_Layout :=
                 Create_Descriptor_Set_Layout
                   (Dev,
                    (1 => (Slot   => 0,
                           Kind   => Uniform_Buffer,
                           Count  => 1,
                           Stages => (Vertex => True, others => False))));
               --  'Unchecked_Access: DSL is stack-local and the reference is
               --  call-transient (Create_* copies the raw handle, retains
               --  nothing), so this is sound -- DSL outlives the call.
               PL : Pipeline_Layout :=
                 Create_Pipeline_Layout (Dev, (1 => DSL'Unchecked_Access));
            begin
               Put_Line ("descriptor-set layout:           valid="
                         & Boolean'Image (DSL.Is_Valid));
               Put_Line ("pipeline layout (1 set layout):  valid="
                         & Boolean'Image (PL.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (PL.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys both automatically ...");
            end;
            Put_Line ("pipeline layout + set layout destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Pipelinelayout_Demo;
