#!/usr/bin/env bash
# Build the TX15 WASM simulator module from EdgeTX source.
#
#   tests/sim/build_wasm.sh <edgetx-ref> <out-dir>
#
# Needed because https://edgetx-simulator.pages.dev/ currently serves HTML for
# the .wasm downloads that edgetx-cli expects. Uses EdgeTX's own
# tools/build-wasm-modules.sh, which fetches the WASI SDK itself.
# Requires: git, cmake, a C/C++ toolchain, python3 >= 3.11 with pip.
set -euo pipefail

REF="${1:?usage: build_wasm.sh <edgetx-ref> <out-dir>}"
OUT="${2:?usage: build_wasm.sh <edgetx-ref> <out-dir>}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"

SRC="$(mktemp -d)/edgetx"
echo ">> cloning EdgeTX ${REF}"
git clone --quiet --depth 1 --branch "$REF" --recurse-submodules --shallow-submodules \
  https://github.com/EdgeTX/edgetx "$SRC"

cd "$SRC"
# EdgeTX's build-time Python deps (pyproject.toml [project].dependencies),
# installed into the python3 that CMake's find_package(Python3) will pick up.
# (A uv venv is NOT seen by that lookup.)
echo ">> python deps into $(command -v python3)"
DEPS="$(python3 -c 'import tomllib;print(" ".join(tomllib.load(open("pyproject.toml","rb"))["project"]["dependencies"]))')"
python3 -m pip install --quiet $DEPS

echo ">> building tx15 WASM module"
FLAVOR=tx15 tools/build-wasm-modules.sh "$SRC" "$SRC/output"

WASM="$SRC/output/edgetx-tx15-simulator.wasm"
if [[ "$(head -c 4 "$WASM" | od -An -tx1 | tr -d ' \n')" != "0061736d" ]]; then
  echo "!! $WASM is not a WASM binary" >&2
  exit 1
fi
cp "$WASM" "$OUT/"
echo ">> wrote $OUT/edgetx-tx15-simulator.wasm ($(du -h "$WASM" | cut -f1))"
