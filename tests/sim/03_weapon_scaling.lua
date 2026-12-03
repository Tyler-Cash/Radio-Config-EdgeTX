-- 03 weapon scaling (reversible ESC): bottom 0 %, mid 50 %, top 100 %;
-- reverse direction is the mirror image (0 / -50 / -100 %).
-- From build_model.py: WpnF = I2 * 50 % + 50 %, WpnR = I2 * -50 % - 50 %.
log("== 03 weapon scaling")
boot()
arm_from_idle()

local points = { {-1, 0}, {-0.5, HALF / 2}, {0, HALF}, {0.5, HALF * 3 / 2}, {1, FULL} }

log("-- forward (SA up, GV1 0)")
sa(SA_UP)
for _, p in ipairs(points) do weapon(p[1]); settle(); expect_ch(3, p[2], string.format("fwd stick %+.1f", p[1])) end

log("-- reverse (SA mid)")
weapon(-1); sa(SA_MID); settle()
for _, p in ipairs(points) do weapon(p[1]); settle(); expect_ch(3, -p[2], string.format("rev stick %+.1f", p[1])) end
pass()
