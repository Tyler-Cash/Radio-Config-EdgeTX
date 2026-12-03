-- 07 caution state L12 = !L3 AND !L1: true when safe (latch not set) and the
-- weapon stick is raised; false otherwise.
log("== 07 caution L12")
boot()

weapon(-1); settle(); expect_ls(12, false, "safe, stick idle")
weapon(0);  settle(); expect_ls(12, true,  "safe, stick mid")
weapon(1);  settle(); expect_ls(12, true,  "safe, stick top")

log("-- SE down into a raised stick: latch not set, so still 'safe' -> caution")
arm(); settle(); expect_ls(3, false, "latch"); expect_ls(12, true, "armed-but-blocked, stick top")

log("-- properly armed: no caution")
weapon(-1); settle(); expect_ls(12, false, "armed, idle")
weapon(1);  settle(); expect_ls(12, false, "armed, stick top")

log("-- disarm with stick raised: caution again")
disarm(); settle(); expect_ls(12, true, "safe again, stick top")
pass()
