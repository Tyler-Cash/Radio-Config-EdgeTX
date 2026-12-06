-- 07 caution vs arm-blocked alerts:
--   L7 caution      = SE up (safe)  AND weapon stick raised
--   L8 arm blocked = SE down       AND latch L3 not set (armed into a raised
--                     stick), 0.5 s delay. Fails safe (CH3 = -100 %, stop) and alerts.
-- Exactly one of them is on whenever the weapon is not live and the stick is up.
log("== 07 caution L7 / arm-blocked L8")
boot()

local function state(caution, blocked, what)
  expect_ls(7, caution, what .. " (caution)")
  expect_ls(8, blocked, what .. " (arm blocked)")
end

weapon(-1); settle(); state(false, false, "safe, stick idle")
weapon(0);  settle(); state(true,  false, "safe, stick mid")
weapon(1);  settle(); state(true,  false, "safe, stick top")

log("-- SE down into a raised stick: NOT armed, arm-blocked alert instead of caution")
arm(); settle(1)
expect_ls(3, false, "latch")
expect_ch(3, -FULL, "weapon stays at stop")
state(false, true, "arm blocked, stick top")

log("-- stick to idle: latch sets, alerts clear")
weapon(-1); settle(1); state(false, false, "armed, idle")
weapon(1);  settle();  state(false, false, "armed, stick top")

log("-- normal arm from idle: no arm-blocked blip")
disarm(); weapon(-1); settle(1)
arm(); settle(1)
expect_ls(3, true, "latch")
state(false, false, "armed from idle")

log("-- disarm with stick raised: caution")
weapon(1); settle(); disarm(); settle(); state(true, false, "safe again, stick top")
pass()
