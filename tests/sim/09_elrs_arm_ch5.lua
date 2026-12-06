-- 09 ELRS arm channel: CH5 = SE (up -100 %, down +100 %), independent of the
-- weapon latch. The weapon on CH3 must still obey the soft-arm latch.
log("== 09 ELRS arm on CH5")
boot()

expect_ch(5, -FULL, "SE up -> ELRS disarmed")

log("-- SE down into a raised weapon stick: ELRS armed, weapon still blocked")
weapon(1); settle(); arm(); settle(1)
expect_ch(5, FULL, "SE down -> ELRS armed")
expect_ls(3, false, "latch (armed into raised stick)")
expect_ch(3, -FULL, "weapon blocked (stop)")

log("-- idle then up: weapon live, CH5 unchanged")
weapon(-1); settle(); weapon(1); settle()
expect_ch(3, FULL, "weapon live")
expect_ch(5, FULL, "ELRS armed")

log("-- SE up: both drop")
disarm(); settle(0.2)
expect_ch(5, -FULL, "SE up -> ELRS disarmed")
expect_ch(3, -FULL, "weapon at stop")

log("-- CH5 ignores the sticks")
steer(1); drive(1); settle()
expect_ch(5, -FULL, "sticks moved, SE up")
pass()
