-- 04 direction logic, GV1 = 0: SA up = normal; mid = weapon reversed;
-- down = weapon AND steering reversed. CH2 (forward/back) never reversed.
log("== 04 direction via SA (GV1 = 0)")
boot()
expect_eq(gvar.get(1, 1), 0, "GV1")
arm_from_idle()
weapon(1); steer(1); drive(1)

local cases = {
  -- sa,      name,   weapon, steer, L5,    L6,    L9
  { SA_UP,   "up",    FULL,  FULL,  false, false, false },
  { SA_MID,  "mid",  -FULL,  FULL,  true,  true,  false },
  { SA_DOWN, "down", -FULL, -FULL,  true,  true,  true  },
}
for _, c in ipairs(cases) do
  sa(c[1]); settle()
  log("-- SA %s", c[2])
  expect_ch(3, c[3], "weapon, SA " .. c[2])
  expect_ch(1, c[4], "steer right, SA " .. c[2])
  expect_ch(2, FULL, "drive fwd, SA " .. c[2])
  expect_ls(4, false, "GV1 reversed")
  expect_ls(5, c[5], "SA mid/down")
  expect_ls(6, c[6], "net weapon reverse")
  expect_ls(9, c[7], "SA down (steer reverse)")
end
pass()
