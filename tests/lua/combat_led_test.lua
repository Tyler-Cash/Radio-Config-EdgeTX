-- STANDALONE test for sdcard/SCRIPTS/RGBLED/combat.lua with a STUBBED EdgeTX API.
-- Not a simulator test: edgetx-cli has no way to read the gimbal RGB LEDs, so
-- this checks the script's own logic (colours per state) in plain Lua 5.4.
--
--   lua tests/lua/combat_led_test.lua        (run from the repo root)
--
-- Exits non-zero on the first failed assertion.

local SCRIPT = arg[1] or "sdcard/SCRIPTS/RGBLED/combat.lua"

-- ---------------------------------------------------------------- stubs ----
local values, leds, now, applied = {}, {}, 0, 0

function getFieldInfo(name) return { id = name } end
function getValue(id) return values[id] end
function getTime() return now end
function setRGBLedColor(i, r, g, b) leds[i] = { r, g, b } end
function applyRGBLedColors() applied = applied + 1 end

local checks = 0
local function fail(fmt, ...) print("FAIL: " .. string.format(fmt, ...)); os.exit(1) end

local function ring(lo, hi, want, what)
  for i = lo, hi do
    local c = leds[i]
    if not c or c[1] ~= want[1] or c[2] ~= want[2] or c[3] ~= want[3] then
      fail("%s: LED %d = %s, expected {%d,%d,%d}", what, i,
           c and string.format("{%d,%d,%d}", c[1], c[2], c[3]) or "unset", want[1], want[2], want[3])
    end
  end
  checks = checks + 1
  print(string.format("  ok  %s: LEDs %d-%d = {%d,%d,%d}", what, lo, hi, want[1], want[2], want[3]))
end
local function right(want, what) ring(0, 9, want, "right/battery " .. what) end
local function left(want, what)  ring(10, 19, want, "left/weapon " .. what) end

local script = assert(loadfile(SCRIPT))()
script.init()

local function frame(v)
  values.RxBt, values.thr, values.ls3 = v.batt or 0, v.thr or -1024, v.l3 or -1024
  now = v.t or 0
  leds = {}
  script.run()
end

print("== combat.lua (stubbed API)")

-- Battery ring (2S: 8.4 V full green -> 6.6 V red; no telemetry -> off)
frame{ batt = 0 };    right({0, 0, 0},     "no telemetry")
frame{ batt = 8.4 };  right({0, 255, 0},   "8.4 V full")
frame{ batt = 7.5 };  right({255, 255, 0}, "7.5 V half")
frame{ batt = 6.6 };  right({255, 0, 0},   "6.6 V dead")
frame{ batt = 6.0 };  right({255, 0, 0},   "6.0 V below dead (clamped)")
frame{ batt = 9.0 };  right({0, 255, 0},   "9.0 V above full (clamped)")

-- Weapon ring (armed = latch L3 via getValue("ls3"), not the raw SE switch)
frame{ l3 = -1024, thr = -1024 };          left({0, 0, 0},       "safe, idle -> off")
frame{ l3 = -1024, thr = -1024 + 30 };     left({0, 0, 0},       "safe, inside deadband -> off")
frame{ l3 = -1024, thr = 0, t = 0 };       left({128, 0, 128},   "safe + commanding, blink on")
frame{ l3 = -1024, thr = 0, t = 20 };      left({0, 0, 0},       "safe + commanding, blink off")
frame{ l3 = -1024, thr = 1024, t = 41 };   left({128, 0, 128},   "safe + full, next blink on")
-- SE down into a raised stick: latch L3 off -> still the warning, never the armed ramp
frame{ l3 = -1024, thr = 1024, t = 0 };    left({128, 0, 128},   "arm blocked (L3 off), stick up -> purple")
frame{ l3 = 1024, thr = -1024 };           left({0, 0, 40},      "armed, idle -> dim blue")
frame{ l3 = 1024, thr = 0 };               left({77, 128, 148},  "armed, mid")
frame{ l3 = 1024, thr = 1024 };            left({153, 255, 255}, "armed, full -> bright cyan")

if applied == 0 then fail("applyRGBLedColors never called") end

-- Radio without RGB LED API: script must be a silent no-op
setRGBLedColor, applyRGBLedColors = nil, nil
local s2 = assert(loadfile(SCRIPT))()
s2.init()
local okrun, err = pcall(s2.run)
if not okrun then fail("run() without LED API raised: %s", err) end
checks = checks + 1
print("  ok  no LED API -> run() is a no-op")

print(string.format("PASS: %d checks", checks))
