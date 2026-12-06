-- 06 soft-arm latch (L1/L2/L3 + OVERRIDE_CHANNEL on !L3):
-- live only after SE down AND stick seen at idle; arming into a raised stick
-- keeps CH3 at -100 % (stop) until the stick returns to idle; SE up disarms at
-- once and forces CH3 to -100 %; re-arming needs idle again.
log("== 06 soft-arm latch")
boot()

log("-- safe, stick raised: weapon stays off")
weapon(1); settle()
expect_ls(1, false, "stick raised -> not idle")
expect_ls(3, false, "safe")
expect_ch(3, -FULL, "safe + raised")

log("-- arm INTO a raised stick: latch must not set")
arm(); settle(1)
expect_ls(2, false, "armed AND idle")
expect_ls(3, false, "latch")
expect_ch(3, -FULL, "armed into raised stick")
expect_ls(8, true, "arm-blocked alert")
weapon(0); settle()
expect_ch(3, -FULL, "still blocked at mid-stick")

log("-- stick back to idle: latch sets, weapon at stop")
weapon(-1); settle()
expect_ls(1, true, "idle")
expect_ls(3, true, "latch set")
expect_ch(3, -FULL, "armed at idle")
settle(); expect_ls(8, false, "arm-blocked alert cleared")

log("-- now live")
weapon(1); settle()
expect_ls(3, true, "latch holds with stick raised")
expect_ch(3, FULL, "armed, top")

log("-- SE up at full stick: immediate disarm, CH3 forced to stop")
disarm(); settle(0.2)
expect_ls(3, false, "latch reset by SE up")
expect_ch(3, -FULL, "disarmed at full stick")

log("-- re-arm with stick still up: must stay off")
arm(); settle(1)
expect_ls(3, false, "latch after re-arm into raised stick")
expect_ch(3, -FULL, "re-armed into raised stick")

log("-- idle again re-enables")
weapon(-1); settle(); weapon(1); settle()
expect_ls(3, true, "latch after idle")
expect_ch(3, FULL, "live again")
pass()
