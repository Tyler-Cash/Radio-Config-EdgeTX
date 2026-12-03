-- @sd: gv1_reversed
-- 05 direction logic, GV1 = 100 (test-only model copy): net weapon direction
-- = GV1 XOR SA. Steering reversal follows SA down only; CH2 never reversed.
log("== 05 direction via GV1 = 100 XOR SA")
boot()
expect_eq(gvar.get(1, 1), 100, "GV1 (FM0) in gv1_reversed model")
arm_from_idle()
weapon(1); steer(1); drive(1)

local cases = {
  -- sa,      name,   weapon, steer, L6
  { SA_UP,   "up",   -FULL,  FULL,  true  },
  { SA_MID,  "mid",   FULL,  FULL,  false },
  { SA_DOWN, "down",  FULL, -FULL,  false },
}
for _, c in ipairs(cases) do
  sa(c[1]); settle()
  log("-- SA %s", c[2])
  expect_ls(4, true, "GV1 reversed")
  expect_ls(6, c[5], "net weapon reverse")
  expect_ch(3, c[3], "weapon, SA " .. c[2])
  expect_ch(1, c[4], "steer right, SA " .. c[2])
  expect_ch(2, FULL, "drive fwd, SA " .. c[2])
end
pass()
