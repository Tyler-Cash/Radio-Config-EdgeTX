-- 08 low-voltage alarms L10/L11 (RxBt < 7.0 V / 6.6 V, 1 s sustain).
-- PARTIAL: edgetx-cli cannot inject telemetry, so this only proves the alarms
-- do NOT fire with no telemetry (no false alarm at boot / during use).
-- The thresholds themselves are not covered (see tests/README coverage table).
log("== 08 low-voltage alarms without telemetry (partial)")
boot()
settle(2)   -- longer than the 1 s sustain
expect_ls(10, false, "low-volt warn, no telemetry")
expect_ls(11, false, "low-volt critical, no telemetry")
arm_from_idle(); weapon(1); settle(2)
expect_ls(10, false, "low-volt warn, armed at full, no telemetry")
expect_ls(11, false, "low-volt critical, armed at full, no telemetry")
pass()
