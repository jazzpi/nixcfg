# linux-firmware (amdgpu blobs, yellow_carp / Rembrandt DMCUB)

- **Source rev:** nixpkgs 8ffbc60b (nixos-26.11) and e713fda5 (unstable), both
  `linux-firmware-20261124` (same out path `vfzvaki8…`); pinned baseline 08beff6c = `20260810`.
  Upstream linux-firmware checked at 45a6ea8a (2026-11-29).
- **Key files:** `$out/lib/firmware/amdgpu/yellow_carp_dmcub.bin` (uncompressed in the base
  `linux-firmware` output; `-zstd` variants are separate derivations).

## Checking an AMD blob's version without booting
The amdgpu common firmware header stores `ucode_version` as a LE u32 at offset 0x10:
`od -An -tx4 -j16 -N4 <blob>`. The kernel prints the same value as
`Loading DMUB firmware via PSP: version=0x…`. `git hash-object <store-blob>` maps a store file
back to an upstream linux-firmware blob (`git rev-parse <tag>:amdgpu/<file>`), which is how to
tell whether nixpkgs ships a reverted vs. new blob.

## 20260910 yellow_carp DMCUB regression (history)
| upstream tag | yellow_carp_dmcub ucode_version | status |
|---|---|---|
| 20260810 | 0x0400004C | works |
| 20260910 | 0x0400004A (downgrade, commit ed94b355) | PSP rejects: "Error getting DMUB FW meta info: 4", black screen |
| 20260916 | 0x0400004C (revert a9f025fe, byte-identical to 20260810) | works |
| 20261019, 20261124 | 0x04000050 (commit 9ff0f3ab, DMCUB release 0.1.80.0) | no load-failure reports found as of 2026-11-30 |

Refs: Fedora rhbz#2532947, drm/amd work_items 5803/5805/5809/5813/5837, nixpkgs#562919.
Pins to pre-20260910 firmware for this bug are obsolete from 20260916 on. If amdgpu loads
from the initrd, its copy of the blob is what counts, so a firmware change takes effect only
after the initrd is regenerated and the machine reboots. Several Fedora users still saw the
bad version after upgrading for this reason.
