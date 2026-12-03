#!/usr/bin/env bash
# Run every simulator scenario (tests/sim/NN_*.lua) and fail if any fails.
#
#   tests/sim/run.sh            # all scenarios
#   tests/sim/run.sh 06         # only scenarios whose filename contains "06"
#
# Env:
#   EDGETX_CLI   path to edgetx-cli          (default: edgetx-cli on PATH)
#   SIM_WASM     a built edgetx-tx15-simulator.wasm to install into the CLI
#                cache first (default: use whatever is already cached)
#   SIM_WORK     scratch dir for SD cards/logs (default: mktemp)
#   SIM_TIMEOUT  per-scenario CLI timeout     (default: 120s)
#
# Each scenario runs in a fresh simulator process. Before each run the CLI's
# settings dir is wiped, because the simulator writes radio/model state there
# and reads it in preference to the SD card.
set -uo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$REPO"

CLI="${EDGETX_CLI:-edgetx-cli}"
RADIO="RadioMaster TX15"
WORK="${SIM_WORK:-$(mktemp -d)}"
TIMEOUT="${SIM_TIMEOUT:-120s}"
FILTER="${1:-}"
mkdir -p "$WORK"; WORK="$(cd "$WORK" && pwd)"

case "$(uname)" in
  Darwin) CACHE="$HOME/Library/Caches" ;;
  *)      CACHE="${XDG_CACHE_HOME:-$HOME/.cache}" ;;
esac
SIMCACHE="$CACHE/edgetx-cli/simulator"

if [[ -n "${SIM_WASM:-}" ]]; then
  mkdir -p "$SIMCACHE/wasm"
  cp "$SIM_WASM" "$SIMCACHE/wasm/edgetx-tx15-simulator.wasm"
fi

echo "== build model (build_model.py)"
python3 build_model.py || exit 1
echo "== prepare SD cards in $WORK"
python3 tests/sim/prepare_sd.py "$WORK" || exit 1

passed=(); failed=()
for t in $(ls tests/sim/[0-9][0-9]_*.lua | sort); do
  name="$(basename "$t" .lua)"
  [[ -n "$FILTER" && "$name" != *"$FILTER"* ]] && continue
  variant="$(sed -n 's/^-- @sd: *\([a-z0-9_]*\).*/\1/p' "$t" | head -1)"
  variant="${variant:-default}"
  script="$WORK/$name.lua"
  cat "$WORK/config.lua" tests/sim/lib.lua "$t" > "$script"
  rm -rf "$SIMCACHE"/*/settings

  echo
  echo "== $name  (sd: $variant)"
  ( cd "$WORK" && "$CLI" dev simulator --radio "$RADIO" --headless \
      --sdcard "$WORK/sd/$variant" --script "$script" --timeout "$TIMEOUT" ) \
      > "$WORK/$name.log" 2>&1
  rc=$?
  # CLI chatter (catalog/firmware lines) stays in the log; show the scenario output
  grep -v -E '^\s*(⏳|✓|ℹ)|Downloading firmware' "$WORK/$name.log"
  if [[ $rc -eq 0 ]] && grep -q '^PASS' "$WORK/$name.log"; then
    passed+=("$name")
  else
    echo "!! $name failed (exit $rc) -- full log: $WORK/$name.log"
    failed+=("$name")
  fi
done

echo
echo "== summary: ${#passed[@]} passed, ${#failed[@]} failed"
for n in "${failed[@]}"; do echo "   FAILED: $n"; done
[[ ${#passed[@]} -gt 0 && ${#failed[@]} -eq 0 ]]
