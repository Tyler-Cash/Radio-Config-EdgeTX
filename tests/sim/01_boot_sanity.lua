-- 01 boot sanity: the intended model loaded with the intended radio setup.
-- Proves the harness itself (SD overlay, radio.yml, Mode 2) before trusting the rest.
log("== 01 boot sanity")
boot()

expect_eq(channel.mix_count(), CFG.MIX_COUNT, "active mix lines (model " .. CFG.MODEL_NAME .. ")")
expect_eq(channels_with_mixes(), #CFG.CHANNELS_USED, "channels with mix lines")

-- Neutral pose: safe, weapon idle -> idle LS on, nothing armed, weapon at stop (-100 %)
expect_ls(1, true,  "weapon stick at bottom is idle")
expect_ls(3, false, "boot disarmed")
expect_ch(3, -FULL, "weapon at stop (1000 us) at boot")
expect_ch(1, 0, "steering centred")
expect_ch(2, 0, "drive centred")
pass()
