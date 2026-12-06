-- 03 weapon scaling (one-way ESC): armed, the left stick maps straight through,
-- bottom -100 % (1000 us, stop) .. mid 0 % .. top +100 % (2000 us, full).
-- SA no longer reverses the weapon (a one-way ESC can't).
log("== 03 weapon scaling (one-way)")
boot()
arm_from_idle()

local points = { {-1, -FULL}, {-0.5, -HALF}, {0, 0}, {0.5, HALF}, {1, FULL} }
for _, p in ipairs(points) do
  weapon(p[1]); settle(); expect_ch(3, p[2], string.format("stick %+.1f", p[1]))
end

log("-- SA mid/down do not reverse the weapon")
weapon(1)
sa(SA_MID);  settle(); expect_ch(3, FULL, "stick top, SA mid")
sa(SA_DOWN); settle(); expect_ch(3, FULL, "stick top, SA down")
pass()
