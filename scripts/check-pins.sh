#!/usr/bin/env bash
# Report every hash-pinned source across ~/Documents/projects whose upstream has
# moved. Each pin is read from its .nix file (so this never goes stale against the
# repo) and compared with what upstream offers now. Run: bash scripts/check-pins.sh
# Needs: gh (authenticated), curl, jq, nix. Exits 1 if anything is outdated.
set -uo pipefail
P=$(cd "$(dirname "$0")/../.." && pwd)
rc=0

# report <name> <pinned> <latest> [note]
report() {
  if [ -z "$3" ]; then
    printf '%-22s %-24s %-24s %s\n' "$1" "$2" "?" "CHECK FAILED ${4:-}"; rc=1
  elif [ "$2" = "$3" ]; then
    printf '%-22s %-24s %-24s %s\n' "$1" "$2" "$3" "ok"
  else
    printf '%-22s %-24s %-24s %s\n' "$1" "$2" "$3" "OUTDATED ${4:-}"; rc=1
  fi
}
# first `version = "..."` (or other attr) in a file
attr() { grep -m1 -oP "$1 = \"\K[^\"]+" "$2"; }
gh_latest() { gh api "repos/$1/releases/latest" -q .tag_name 2>/dev/null | sed 's/^v//'; }

printf '%-22s %-24s %-24s %s\n' PIN PINNED UPSTREAM STATUS

f=$P/ninjarmm-ncplayer/package.nix
# NinjaOne has no release feed; the AUR package tracks the same RPM.
report ncplayer "$(attr version "$f")" \
  "$(curl -fsS 'https://aur.archlinux.org/rpc/v5/info?arg[]=ninjarmm-ncplayer' | jq -r '.results[0].Version' | sed 's/-[0-9]*$//')" \
  "(AUR; see ninjarmm-ncplayer/README.md)"

f=$P/itera.personal/hosts/apps/dream/exiled-exchange-2.nix
report exiled-exchange-2 "$(attr version "$f")" "$(gh_latest Kvan7/Exiled-Exchange-2)"

f=$P/itera.personal/hosts/apps/dream/stability-matrix.nix
report stability-matrix "$(attr version "$f")" "$(gh_latest LykosAI/StabilityMatrix)"

f=$P/itera.personal/hosts/apps/dream/orca-slicer-mcp.nix
report orca-slicer-mcp "$(attr version "$f")" "$(gh_latest MaxEllis/OrcaSlicer)"
# OrcaSlicer 2.6.0 has a built-in MCP server: once nixpkgs ships it, retire the fork
# (see the TODO in orca-slicer-mcp.nix).
v=$(cd "$P/itera.personal" && nix eval --raw --inputs-from . nixpkgs#orca-slicer.version 2>/dev/null)
if [ -z "$v" ]; then
  report orca-slicer-2.6 "<2.6.0" "" "(nixpkgs orca-slicer)"
elif [ "$(printf '%s\n' 2.6.0 "$v" | sort -V | head -1)" = 2.6.0 ]; then
  printf '%-22s %-24s %-24s %s\n' orca-slicer-2.6 "<2.6.0" "$v" "RETIRE orca-slicer-mcp fork, use built-in MCP"; rc=1
else
  report orca-slicer-2.6 "$v" "$v" "(nixpkgs; waiting for 2.6.0)"
fi

f=$P/itera.personal/hosts/apps/common/reddit-mcp.nix
report reddit-mcp-server "$(attr version "$f")" \
  "$(curl -fsS https://registry.npmjs.org/reddit-mcp-server/latest | jq -r .version)" "(npm)"

f=$P/freetoken/pkgs/freetoken-desktop/default.nix
# Only pre-releases exist, so /releases/latest 404s; take the newest of any kind.
report freetoken-desktop "$(attr version "$f")" \
  "$(gh api 'repos/FlashML-org/FreeToken-Web/releases?per_page=1' -q '.[0].tag_name' 2>/dev/null | sed 's/^v//')"

f=$P/freetoken/pkgs/freetoken/default.nix
report freetoken "$(attr rev "$f" | cut -c1-7)" \
  "$(gh api repos/FlashML-org/FreeToken/commits/main -q .sha 2>/dev/null | cut -c1-7)" "(main commit)"

f=$P/freetoken/pkgs/flashlib/default.nix
report flashlib "$(attr version "$f")" \
  "$(curl -fsS https://pypi.org/pypi/flashlib/json | jq -r .info.version)" "(freetoken pins ==; bump only if it does)"

# The NVIDIA wheels must match what freetoken's locked nixpkgs builds from source.
f=$P/freetoken/pkgs/nvidia-wheels/default.nix
for pkg in nccl libnvshmem; do
  pinned=$(grep -A2 "pname = \"$pkg\"" "$f" | grep -oP 'version = "\K[^"]+')
  want=$(cd "$P/freetoken" && nix eval --raw --inputs-from . "nixpkgs#cudaPackages.$pkg.version" 2>/dev/null | sed 's/-[0-9]*$//')
  report "$pkg-wheel" "$pinned" "$want" "(vs nixpkgs cudaPackages)"
done

f=$P/itera/pkgs/itera-mono/package.nix
report ligaturizer "$(attr rev "$f" | cut -c1-7)" \
  "$(gh api repos/ToxicFrog/Ligaturizer/commits/master -q .sha 2>/dev/null | cut -c1-7)" "(master commit)"
report fira-code "$(grep -m1 -oP 'FiraCode/releases/download/\K[^/]+' "$f")" "$(gh_latest tonsky/FiraCode)"

# Tenant-pinned: the download URL always serves the tenant's current client.
f=$P/itera.personal/hosts/apps/work/netskope.nix
report netskope-client "$(attr hash "$f" | cut -c8-19)" \
  "$(nix store prefetch-file --json --name NSClient.run https://download-lselectric.goskope.com/dlr/linux/get 2>/dev/null | jq -r .hash | cut -c8-19)" \
  "(re-pin per comment in netskope.nix)"

# Not an upgrade feed: the block goes away once linux-firmware ships the BT blob.
fw=$(curl -fsS 'https://gitlab.com/api/v4/projects/kernel-firmware%2Flinux-firmware/repository/tree?path=mediatek/mt7927&per_page=100' | jq -r '.[].name')
if [ -z "$fw" ]; then report mt7927-bt-firmware pinned ""
elif grep -q BT_RAM_CODE <<<"$fw"; then report mt7927-bt-firmware pinned upstream "(linux-firmware ships it: drop the block in dream.nix)"
else report mt7927-bt-firmware pinned pinned "(not in linux-firmware yet)"; fi

echo
echo "Not checked here: falcon-sensor hash (itera.personal hosts/apps/work/falcon-sensor.nix) needs"
echo "Falcon API creds; list installers with the falcon MCP (falcon_sensor) or find-sensor."
exit $rc
