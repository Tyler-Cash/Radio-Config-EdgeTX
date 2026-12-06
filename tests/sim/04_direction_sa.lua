-- 04 SA: down = steering reversed (L4); up/mid normal. The weapon and
-- forward/back (CH2) are never reversed.
log("== 04 steering reverse via SA")
boot()
arm_from_idle()
weapon(1); steer(1); drive(1)

local cases = {
  -- sa,      name,   steer,  L4
  { SA_UP,   "up",    FULL,  false },
  { SA_MID,  "mid",   FULL,  false },
  { SA_DOWN, "down", -FULL,  true  },
}
for _, c in ipairs(cases) do
  sa(c[1]); settle()
  log("-- SA %s", c[2])
  expect_ch(1, c[3], "steer right, SA " .. c[2])
  expect_ch(2, FULL, "drive fwd, SA " .. c[2])
  expect_ch(3, FULL, "weapon top, SA " .. c[2])
  expect_ls(4, c[4], "SA down (steer reverse)")
end
pass()
