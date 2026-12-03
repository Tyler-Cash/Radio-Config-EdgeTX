-- 01 boot sanity: the intended model loaded with the intended radio setup.
-- Proves the harness itself (SD overlay, radio.yml, Mode 2) before trusting the rest.
log("== 01 boot sanity")
boot()

expect_eq(channel.mix_count(), CFG.MIX_COUNT, "active mix lines (model " .. CFG.MODEL_NAME .. ")")
for _, c in ipairs(CFG.CHANNELS_USED) do expect_eq(channel.used(c), true, "CH" .. c .. " in use") end
expect_eq(channel.used(4), false, "CH4 in use")
expect_eq(gvar.get(1, 1), 0, "GV1 (FM0) in default model")

-- Neutral pose: safe, weapon idle -> idle LS on, nothing armed, weapon off
expect_ls(1, true,  "weapon stick at bottom is idle")
expect_ls(3, false, "boot disarmed")
expect_ch(3, 0, "weapon off at boot")
expect_ch(1, 0, "steering centred")
expect_ch(2, 0, "drive centred")
pass()
