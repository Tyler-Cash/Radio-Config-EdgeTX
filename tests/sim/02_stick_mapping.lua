-- 02 stick mapping (Mode 2): CH1 = Rud (LH), CH2 = Ele (RV), CH3 = Thr (LV).
-- Each channel responds only to its own stick.
log("== 02 stick mapping")
boot()
arm_from_idle()             -- so CH3 is live and can show whether it moves
weapon(0); settle()         -- weapon at mid: CH3 = 0 % (one-way ESC: half speed)
local w = 0

log("-- LH (left stick L/R) -> CH1 only")
steer(1);  settle(); expect_ch(1,  FULL, "LH right"); expect_ch(2, 0, "LH right"); expect_ch(3, w, "LH right")
steer(-1); settle(); expect_ch(1, -FULL, "LH left");  expect_ch(2, 0, "LH left");  expect_ch(3, w, "LH left")
steer(0)

log("-- RV (right stick U/D) -> CH2 only")
drive(1);  settle(); expect_ch(2,  FULL, "RV up");   expect_ch(1, 0, "RV up");   expect_ch(3, w, "RV up")
drive(-1); settle(); expect_ch(2, -FULL, "RV down"); expect_ch(1, 0, "RV down"); expect_ch(3, w, "RV down")
drive(0)

log("-- LV (left stick U/D) -> CH3 only")
weapon(1); settle(); expect_ch(3, FULL, "LV top"); expect_ch(1, 0, "LV top"); expect_ch(2, 0, "LV top")
weapon(0)

log("-- RH (right stick L/R) -> none of CH1-3")
aileron(1);  settle(); expect_ch(1, 0, "RH right"); expect_ch(2, 0, "RH right"); expect_ch(3, w, "RH right")
aileron(-1); settle(); expect_ch(1, 0, "RH left");  expect_ch(2, 0, "RH left");  expect_ch(3, w, "RH left")
pass()
