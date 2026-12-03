-- STANDALONE test for the generated sdcard/SCRIPTS/FUNCTIONS/rpmmax.lua with a
-- STUBBED EdgeTX API (plain Lua 5.4). The simulator can't inject RPM telemetry
-- or observe tones, so this is the only coverage of the "at max RPM" beep.
--
--   lua tests/lua/rpm_beep_test.lua <RPM_MAX> <BEEP_PCT> <REARM_PCT>
-- (CI passes the values from build_model.py CONFIG)

local RPM_MAX, BEEP_PCT, REARM_PCT = tonumber(arg[1]), tonumber(arg[2]), tonumber(arg[3])
assert(RPM_MAX and BEEP_PCT and REARM_PCT, "usage: rpm_beep_test.lua <RPM_MAX> <BEEP_PCT> <REARM_PCT>")
local BEEP_AT, REARM = RPM_MAX * BEEP_PCT // 100, RPM_MAX * REARM_PCT // 100

local rpm, tones = nil, 0
PLAY_NOW = 1
function getValue(name) assert(name == "RPM", "reads sensor " .. tostring(name)); return rpm end
function playTone() tones = tones + 1 end

local checks = 0
local function fail(fmt, ...) print("FAIL: " .. string.format(fmt, ...)); os.exit(1) end
local s = assert(loadfile("sdcard/SCRIPTS/FUNCTIONS/rpmmax.lua"))()

if s.beep_at ~= BEEP_AT or s.rearm_below ~= REARM then
  fail("thresholds %s/%s, expected %d/%d from CONFIG", s.beep_at, s.rearm_below, BEEP_AT, REARM)
end
checks = checks + 1
print(string.format("  ok  thresholds: beep at %d, re-arm below %d (RPM_MAX %d)", BEEP_AT, REARM, RPM_MAX))

-- feed one reading; expect `beeps` new beep events (a beep = 2 tones)
local function step(v, beeps, what)
  rpm = v; local before = tones
  s.run()
  local got = (tones - before) // 2
  if got ~= beeps then fail("%s (RPM %s): %d beeps, expected %d", what, tostring(v), got, beeps) end
  checks = checks + 1
  print(string.format("  ok  %-38s RPM %-6s -> %d beep", what, tostring(v), got))
end

print("== rpmmax.lua (stubbed API)")
step(nil,          0, "sensor not discovered")
step(0,            0, "weapon stopped")
step(BEEP_AT - 1,  0, "just below threshold")
step(BEEP_AT,      1, "reaches threshold")
step(RPM_MAX,      0, "stays up (no repeat)")
step(BEEP_AT - 1,  0, "sags a little")
step(BEEP_AT,      0, "back up without re-arm")
step(REARM,        0, "at re-arm level (not below)")
step(BEEP_AT,      0, "still not re-armed")
step(REARM - 1,    0, "drops below re-arm")
step(BEEP_AT + 50, 1, "spins up again")
print(string.format("PASS: %d checks", checks))
