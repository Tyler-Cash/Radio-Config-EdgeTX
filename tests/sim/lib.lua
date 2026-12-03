-- Shared helpers for the TX15 simulator scenarios.
-- run.sh concatenates: config.lua (generated) + this file + the scenario,
-- so line numbers in CLI error messages are offset by the length of these two.
--
-- Scale: channel outputs are -1024..1024 (100 % = 1024).

FULL = 1024
HALF = 512
TOL  = 24      -- ~2.3 % of full scale: covers stick calibration rounding + small trims
SETTLE = 0.5   -- seconds to let mixer / logical switches update after an input change

local checks = 0

local function fmt_msg(fmt, ...)
  if select("#", ...) == 0 then return fmt end   -- literal text may contain "%"
  return string.format(fmt, ...)
end

function log(fmt, ...) print(fmt_msg(fmt, ...)) end

-- Number of channels that have mix lines. EdgeTX's simuGetChannelsUsed()
-- returns a COUNT, but edgetx-cli's channel.used(i) treats it as a bitmask
-- (bit i-1), so rebuild the count from those bits.
function channels_with_mixes()
  local n = 0
  for i = 1, 16 do if channel.used(i) then n = n + (1 << (i - 1)) end end
  return n
end

function fail(fmt, ...)
  print("FAIL: " .. fmt_msg(fmt, ...))
  dump_state()
  exit(1)
end

function ok(fmt, ...)
  checks = checks + 1
  print("  ok  " .. fmt_msg(fmt, ...))
end

function pass()
  print(string.format("PASS: %d checks", checks))
  exit(0)
end

function settle(s) wait(s or SETTLE) end

-- Sticks: pos -1 .. +1 (bottom/left .. top/right) -> raw analog 0 .. 4096
function stick(name, pos)
  local raw = math.floor(2048 + pos * 2048 + 0.5)
  if raw < 0 then raw = 0 elseif raw > 4096 then raw = 4096 end
  analog(name, raw)
end

-- Mode 2 controls (by function, so scenarios read like the design doc)
function steer(p)  stick("LH", p) end   -- Rud: left stick L/R
function weapon(p) stick("LV", p) end   -- Thr: left stick U/D (-1 = bottom = idle)
function drive(p)  stick("RV", p) end   -- Ele: right stick U/D
function aileron(p) stick("RH", p) end  -- Ail: right stick L/R (unused by the model)

SA_UP, SA_MID, SA_DOWN = -1, 0, 1
function sa(pos) switch("SA", pos) end
function arm()    switch("SE", 1)  end  -- SE down = armed
function disarm() switch("SE", -1) end  -- SE up   = safe

function ls(i) return logicalswitch.get(i) end

function dump_state()
  local s = {}
  for c = 1, 4 do s[#s + 1] = string.format("CH%d=%d", c, channel.get(c)) end
  local on = {}
  for i = 1, math.max(CFG.LS_COUNT, 12) do if ls(i) then on[#on + 1] = "L" .. i end end
  print("  state: " .. table.concat(s, " ") .. "  LS on: " .. (#on > 0 and table.concat(on, ",") or "none")
        .. "  GV1=" .. gvar.get(1, 1))
end

function expect_ch(ch, want, what)
  local got = channel.get(ch)
  if math.abs(got - want) > TOL then
    fail("%s: CH%d = %d, expected %d (+/-%d)", what, ch, got, want, TOL)
  end
  ok("%s: CH%d = %d (want %d)", what, ch, got, want)
end

function expect_ls(i, want, what)
  local got = ls(i)
  if got ~= want then
    fail("%s: L%d = %s, expected %s", what, i, tostring(got), tostring(want))
  end
  ok("%s: L%d = %s", what, i, tostring(got))
end

function expect_eq(got, want, what)
  if got ~= want then fail("%s: got %s, expected %s", what, tostring(got), tostring(want)) end
  ok("%s = %s", what, tostring(got))
end

-- Safe neutral pose: disarmed, SA up, weapon at idle, other sticks centred.
function neutral()
  disarm(); sa(SA_UP)
  weapon(-1); steer(0); drive(0); aileron(0)
  settle()
end

-- Arm the weapon the legitimate way: stick at idle, then SE down.
function arm_from_idle()
  weapon(-1); settle()
  arm(); settle()
  if not ls(3) then fail("arm_from_idle: L3 latch did not set") end
end

-- Wait for the firmware to boot and load the model, then go to neutral.
function boot()
  local t = 0
  while channel.mix_count() ~= CFG.MIX_COUNT and t < 20 do wait(0.5); t = t + 0.5 end
  if channel.mix_count() ~= CFG.MIX_COUNT then
    fail("model not loaded after %ds: %d mixes, expected %d (%s)", t, channel.mix_count(),
         CFG.MIX_COUNT, CFG.MODEL_NAME)
  end
  neutral()
  settle(1)
end
