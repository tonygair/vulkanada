# vulkanada — factory plan (regenerate & verify the real target)

**Target:** the **generated, SPARK-verified, ergonomically-thick, Alire-shipped** Vulkan-Ada binding that obsoletes the hand-written incumbents.
**Date:** 2026-06-07. **Baseline:** builds clean (lib + examples, exit 0) on Bill via `~/dev/vulkanada`.

## Why this, not patching VulkAda
VulkAda (Phaser Cat, LGPL-3, external) is the mature incumbent — 266 hand files, Vulkan 1.4 + every vendor's extensions, real ergonomic thickness. But it ships **no build system, no verification, and hand-authoring defects** (a body whose filename didn't match its unit shipped broken). A binding **stamped from `vk.xml`** can't have those defects *by construction*, can be **regenerated for any Vulkan version**, is **Apache** (vk.xml) not LGPL, and is the only one with a **machine-checked safety layer**. VulkAda is the **ergonomics reference and the bar** — studied, never copied (LGPL).

## Proof boundary (state this precisely; do not overclaim)
SPARK proves the **Ada-side usage discipline** — a dead handle can't be used, a child can't be created from a destroyed parent, parameter contracts hold, no Ada-model runtime errors. It does **not** prove the driver/GPU (foreign C, outside SPARK's model). "Verified" = **misuse made impossible at compile time**, not "proven graphics."

## Baseline — what exists today
- Thin binding generated from `vk.xml` (`vkgen.go` → `src/vk.ads`, 19.5k lines, ~95% core), compiles clean.
- Safety: generated `Safe_<Handle>` (uniform device-children) + hand `Safe_Instance/Device`; proof witnesses (`test/vk_safe_proof.adb`, `vk_safe_gen_proof.adb`).
- First light proven via MoltenVK on the M5.
- Generator-lovelacing begun: `gen-ada/vk_ident_pkg` (naming logic → SPARK, with gnatprove).
- Alire crate scaffolding present (`alire.toml`, GPR split).

**Phase 0 measured (2026-06-07):** builds clean (lib + examples). Coverage: **738/752 commands (~98%, 14 deferred)**, **1362/1735 structs (~78%, 373 deferred = the unions)**. Proof: **8/8 checks proved, 0 unproved** — but the proven surface is tiny (the safety witnesses; the whole thin binding is `SPARK_Mode => Off`, correctly, as raw C imports). So today's "verified" = a small green safety demo; **broad proof is Phase 2**, not yet built. Don't let "SPARK-verified" oversell 8 checks.

## The plan — phased, factory-shaped
Each phase notes the **mechanism**: *gen* = deterministic generation (extend the Go generators — the right tool, not LLM); *forge* = the LLM spec→forge→gate pipeline; *lovelace* = re-express a generator in verified SPARK.

**Phase 0 — Baseline & shippable skeleton (small).**
- Run `gnatprove -P examples.gpr` → record **exactly what's proven today** (the bar).
- Run `vkgen` → record coverage stats (structs/commands + deferred counts) → quantify the gap.
- Publish the Alire crate as v0.1 (thin + thin-safe, honest "early" status).
- *Output:* a known baseline + a real shippable artifact. *(first step)*

**Phase 1 — Complete the thin binding (gen).**
- Extend `vkgen.go`: unions + union-typed struct members, platform-external types, batch creators (pipelines) → ~100% core + KHR.
- Then vendor extensions (NV/AMD/Intel/QCOM/…) as increments, to match VulkAda's breadth.
- Each increment: regen → compile-gate. No hand-editing the generated output.
- **Progress 2026-06-07 (branch `binding-completeness`)** — three increments, each regen + compile-gated, committed:
  - Unions → Ada `Unchecked_Union` (`d280e08`): deferred 373 → 343.
  - Arrays of struct/union by value, topo-ordered (`e5c19a3`): 343 → 339.
  - `PFN_*` → `System.Address` + `VKGEN_DIAG` diag (`46eff34`): 339 → 333, +2 commands.
- **Reframed diagnosis (the number to watch is scope, not total):** CORE is **~100%** — only 2 deferred, both legacy aliases (`VariablePointerFeatures`/`ShaderDrawParameterFeatures`). The 333 = **~196 KHR (in scope)** cascading off a small root set + **~135 vendor/platform (OUT of scope — vendors-on-demand per Decision 1).**
  - Alias/promoted types → Ada subtypes (`3862805`): **deferred 333 → 63** — the real lever (the `*2KHR` promoted-to-core aliases). Builds clean.
- **State: core + KHR (macOS) essentially COMPLETE.** The 63 left = 17 Video (`StdVideo*`), 36 NV/vendor/platform (out of scope), and 10 nominally in-scope — of which 9 are **Win32/Xlib/Xcb** surface + external-handle KHR structs (platform-foreign, irrelevant on macOS/MoltenVK). **Exactly one genuinely-relevant in-scope gap remains: `VkAccelerationStructureInstanceKHR`** (ray-tracing bitfield struct). Plus 12 deferred commands.
  - Bitfields → 32-bit rep-clause sub-records (width-sized `Bits_N` components) (`2f0f1ee`): deferred 63 → 53. `test/vk_abi_check.adb` **proves** (Compile_Time_Error) `VkAccelerationStructureInstanceKHR` = 64 bytes / 32-bit words.
- **✅ PHASE 1 COMPLETE for the chosen scope (core + KHR, macOS).** Deferred **373 → 53**, and all 53 are out of scope: 17 Video (`StdVideo*`), ~27 vendor/NV, 9 Win32/Xlib/Xcb (platform-foreign). Five increments committed on `binding-completeness`; library + examples build clean; bitfield ABI verified. **Next:** Phase 2 (broaden the proven safety layer) and Phase 3 (forge the thick ergonomic layer) — the forge-pipeline parts. *(vkgen.go change uncommitted.)*

**Phase 2 — Broaden the proven safety layer (gen + proof).**
- Extend `safegen` beyond uniform handles: full parent-child handle graph, command-buffer recording state, descriptor/pool lifetimes — as **generated SPARK contracts**, each with a gnatprove witness.
- Mechanism: generate contracts + gnatprove gate. (Ada-side discipline only — see proof boundary.)

**Phase 3 — Forge the ergonomic thick layer (forge — the bulk of the value).**
- Per-subsystem idiomatic wrappers on top of the proven thin+safe base: buffers, images, command pools, devices, pipelines, descriptor sets … RAII-style handle objects, Ada arrays↔C marshalling, ergonomic results.
- **This is the factory pipeline's job** — spec → forge → compile-gate (+ prove where contracts apply), **one subsystem per forge unit**, VulkAda's ergonomics as the reference. Dogfooding at scale.
- **Progress 2026-06-08 (`Vk_Fat`, pattern-setter) — Phase 3 kicked off.** The tier's shape is set and validated on **Buffer**. `src/vk_fat.ads` is the hand-authored **moat spec**: a RAII `Limited_Controlled` handle (self-frees on scope exit), a typed `Buffer_Usage_Set` (no raw bitmask), a `Status` enum, and it takes a *proven* `Vk_Safe.Safe_Device` so the safe-tier "no dead device" contract is inherited. `src/vk_fat.adb` is the bootstrap body (typed→C marshalling, drives `Vk_Safe_Gen.Create/Destroy_Buffer`, destroys in `Finalize`). Proof boundary held: the fat tier is trusted ergonomic glue (Finalization is outside SPARK); the machine-checked safety stays in `Vk_Safe`. Library + `test/vk_fat_demo.adb` compile clean (`alr build`, gnatmake -c). Footgun caught: Ada is case-insensitive, so a local `OK : Boolean` collided with the `Status` literal `Ok` → renamed. **Next:** stand up `body-fill-bench` for the vulkan-fat deps (stage `vk.ads` + the safe layer to the Gertrude gnatmake gate) and **forge** the remaining subsystems' bodies from their `.ads` — Image, Command_Pool, Pipeline, Descriptor_Set, Sampler, Render_Pass, ... — the dogfood rollout. **Runtime witness PASSED (2026-06-08, MoltenVK on Bill):** `bin/vk_fat_demo` prints `fat buffer (1024 B, vertex|transfer_dst): valid=TRUE, status=OK`, then auto-frees in `Finalize` — the ergonomic Buffer really allocates a `VkBuffer` on the GPU and RAII-frees it, not just compiles. **Real gap the witness caught (test-the-last-mile, the WHOLE point of the rule):** `vk_safe_gen.adb` imports ~50 vendor/extension `vkCreate*`/`vkDestroy*` (NV / KHR ray-tracing / FUCHSIA / ARM / AMD) as **direct C symbols**; MoltenVK's loader doesn't export them (extension entry points are `vkGetProcAddr`-loaded), so `vk_fat` — the FIRST linked user of the safe layer — failed to LINK (it compiled fine; the proofs are link-blind). Unblocked the demo with `-Wl,-undefined,dynamic_lookup` in examples.gpr. **Proper fix (Phase 2 safegen):** scope `safegen` to core+KHR-in-scope handles (match the thin binding per Decision 1) OR resolve extension entry points via `vkGetDeviceProcAddr` — don't emit direct imports for out-of-scope vendor handles. **safegen scope fix DONE (2026-06-08):** `safegen` now reads the `<feature>` (VK_VERSION_*) blocks and emits Safe_ wrappers for **core handles only** — 20 of them (Buffer, Image, Command_Pool, Pipeline, Descriptor_Pool, Render_Pass, Sampler, Framebuffer, Event, Fence, Semaphore, ...). Extension handles (KHR ray-tracing / NV / FUCHSIA / ARM / ...) are dropped (deferred to a future `vkGetProcAddr` path), since the loader doesn't export their entry points. Result: `vk_fat_demo` links **and runs clean with NO `dynamic_lookup` workaround** (removed from examples.gpr), and the proofs still hold — `gnatprove -P examples.gpr -U`: 19 checks, **9 functional contracts proved (CVC5/Z3), 0 unproved**. This is "trust the forge, fix it when it breaks": one generator change fixes it for the whole tier, no hand-cutting. **Next:** forge the rollout — body-fill the thick bodies for Image, Command_Pool, Pipeline, Descriptor_Pool, ... from their `.ads`, each a vertical slice on its proven Safe_ wrapper; then reclaim the name `Vulkan` (retire bootstrap `vulkan.ads`).
- **Progress 2026-06-08 (evening) — rollout 17/20, Render-critical four DONE.** Render_Pass, Shader_Module, Pipeline_Layout, Framebuffer forged through `body-fill-bench` (new **`-extra-context`** lever — verbatim C struct/constant facts injected into the prompt — plus the `no_pos` tier-3 gate against `'Pos`/`'Val`/`'Enum_Rep` false-greens), GPU-witnessed on Bill, committed `c9dd19d` + `d03d45e`. Full witness sweep: 12 fat demos, all `valid=TRUE`, 0 failures, no regression. **Array-of-handles idiom proven** (Pipeline_Layout / Framebuffer): a local `array (Refs'Range) of aliased Vk.<H>_T` filled via `Raw_Handle (Refs(I).all)`, passed as count + address-of-first; Framebuffer also composes the render pass by `Raw_Handle`. Accessibility note: refs to caller-owned *limited* handles are call-transient (copied into the create-info), so the array specs document `'Unchecked_Access` of stack-local handles. The 3 exotic handles (Descriptor_Update_Template / Sampler_Ycbcr_Conversion / Private_Data_Slot) are scoped out — **17/20 is the target, rollout complete**. Next: the `df_fat_vulkan` Alire deploy (own crate, depends on `df_vulkan`) → then the df_ library catalogue.

**Phase 4 — Lovelace the generators to SPARK (lovelace, longer-term).**
- Continue `gen-ada/`: carry `vkgen`/`safegen` logic from Go into verified SPARK (`vk_ident_pkg` is brick one).
- End state: **registry → verified generator → verified binding** — the whole chain sovereign and proven.

## Decisions (locked 2026-06-07)
1. **Extension breadth:** core + KHR first; **vendor extensions on demand** (NV/AMD/Intel/QCOM/… only when a project pulls them).
2. **Thick-layer depth:** **full VulkAda-parity ergonomics** — not a lean subset.
3. **Order (Claude's call):** **0 → 1 (complete core+KHR thin) → 2 (broaden proven safety over that surface) → 3 (full thick parity over core+KHR)**; then repeat 1→2→3 per vendor as pulled; **4 (lovelace the generators) in parallel, longer-term.** Rationale: the thick layer sits on the thin binding *and* the proven safety, so a surface must be complete + proven before it's thickened.

## First step
**Phase 0:** establish the proof baseline (`gnatprove`) + the vkgen coverage stats, so the starting line is a measured fact, not a guess.
