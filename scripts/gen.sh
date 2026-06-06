#!/usr/bin/env bash
#
# gen.sh — regenerate the Vulkan Ada binding from the vendored Khronos registry,
# deterministically, with no hand-editing.
#
# Unlike the other *_ada binding crates, this one is NOT produced by
# `gcc -fdump-ada-spec`. It is stamped from Khronos's machine-readable registry
# (registry/vk.xml) by two Go generators that parse the XML and emit Ada:
#
#   1. gen/vkgen.go   — vk.xml -> src/vk.ads
#        the thin C-ABI binding: handles, flag types, enums, flag-bit sets,
#        structs (by-value dependency order), and commands. ~19,500 lines.
#   2. gen/safegen.go — vk.xml -> src/vk_safe_gen.{ads,adb}
#        the proof-carrying Safe_<Handle> wrappers for every Vulkan object with
#        the uniform device-child lifecycle (vkCreate<X>/vkDestroy<X>), as
#        gnatprove obligations.
#
# Both read the SAME vendored registry/vk.xml and write only their own target
# files. The hand-authored layer (src/vk_safe.{ads,adb}, src/vulkan.ads) is the
# moat and is NOT touched.
#
# INPUT PIN (reproducibility):
#   registry/vk.xml is the vendored Khronos Vulkan registry, committed in-tree.
#     Vulkan-Headers tag : v1.4.353   (VK_HEADER_VERSION 353)
#     source             : https://github.com/KhronosGroup/Vulkan-Headers
#                          registry/vk.xml at that tag
#     sha256             : 5ae48259c0196c3832a5a86390b016f09051888b132b9439a381f5e25a168b81
#   Generation is therefore self-contained: no download, no network, no Vulkan
#   SDK. To bump Vulkan, drop a newer vk.xml in registry/ (record its tag+sha
#   above) and re-run this script.
#
# STATUS (2026-06-06): byte-faithful. On the committed registry/vk.xml, running
# this script reproduces src/vk.ads, src/vk_safe_gen.ads and src/vk_safe_gen.adb
# exactly — `git diff src/` after a run is empty. That empty diff is the recipe's
# correctness test (cf. box2d-ada/scripts/gen.sh).
#
# Requirements: a Go toolchain (built with go 1.26). Nothing else — the parser is
# pure Go stdlib (encoding/xml).
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

xml="registry/vk.xml"
[ -f "$xml" ] || { echo "error: $xml not found — the vendored Khronos registry is missing" >&2; exit 1; }
command -v go >/dev/null 2>&1 || { echo "error: 'go' not on PATH — install a Go toolchain" >&2; exit 1; }

echo ">> vkgen   $xml -> src/vk.ads"
go run gen/vkgen.go "$xml" src/vk.ads

echo ">> safegen $xml -> src/vk_safe_gen.{ads,adb}"
go run gen/safegen.go "$xml" src

echo ">> done. Verify faithfulness with:  git diff --stat src/   (empty == reproduced)"
