#!/usr/bin/env python3
"""Generate sdcard/MODELS/model3.yml for the TX15 combat robot.

Edit CONFIG, run `python3 build_model.py`, test in the EdgeTX simulator, then
`./deploy.sh`. Source of truth = this file; never hand-edit the card.

Base template: backups/model3.yml.orig (untouched "New Multirotor").
Mode-2 radio, inputs: I0=Rud(left L/R), I1=Ele(right U/D), I2=Thr(left U/D), I3=Ail(right L/R).

CONTROL LAYOUT
  CH1 steering     = Rud  (left stick L/R)      -> BBB white
  CH2 forward/back = Ele  (right stick U/D)     -> BBB yellow
  CH3 weapon       = Thr  (left stick U/D)      -> weapon ESC (REVERSIBLE / 3D)
  CH5 ELRS arm     = SE   (down = armed)        -> receiver arm state

WEAPON (reversible ESC: channel 0% = idle/off, +100% fwd, -100% rev)
  Stick bottom (rest) -> 0% (off).  Mid-stick -> 50%.  Top -> 100%.
  Spin direction = GV1 polarity XOR live SA reversal.
  Disarmed (or armed-but-not-idle-first) -> forced to centre (off).

GV1  (Model -> Global Variables): weapon direction / motor-polarity fix.
     0 = normal, 100 = reversed. One value flips spin direction.

SA (3-pos) live reversal:
  up   = normal
  mid  = weapon reversed
  down = weapon + steering reversed   (forward/back NOT reversed)

ARM = SE (down = armed). Arm is "soft": the weapon only goes live after SE is
down AND the weapon stick has been seen at idle (can't arm into a spun-up stick).
Arming into a raised stick fails safe (not armed) and alerts: L13 repeats the
"disarm" track every 2 s until the stick returns to idle.

2S low-voltage alarms on RxBt (tele10): warn 7.0 V, critical 6.6 V (3.5/3.3 V/cell).
"""
import io, os

HERE = os.path.dirname(os.path.abspath(__file__))
SRC  = os.path.join(HERE, "backups", "model3.yml.orig")
OUT  = os.path.join(HERE, "sdcard", "MODELS", "model3.yml")

# ============================== EDITABLE CONFIG ==============================
NAME        = "ANT"
IDLE_THRESH = -98     # Thr below this = weapon idle (for the soft-arm gate)
VWARN       = 70      # RxBt tenths of a volt: 2S warn  = 7.0 V (3.5 V/cell)
VCRIT       = 66      # RxBt tenths of a volt: 2S crit  = 6.6 V (3.3 V/cell)
VDELAY      = 10      # alarm sustain (tenths of a second) so spin-up sag won't trip it
RXBT        = "tele(10)"

# Weapon "at speed" beep (SCRIPTS/FUNCTIONS/rpmmax.lua, generated below).
# Reads the ESC telemetry sensor BY NAME, so it doesn't depend on the sensor's
# slot or CRSF id. Use the same units the radio shows for the sensor.
RPM_SENSOR    = "RPM"
RPM_MAX       = 12000  # ESC/weapon max RPM (placeholder until measured)
RPM_BEEP_PCT  = 95     # beep once when RPM >= this % of RPM_MAX
RPM_REARM_PCT = 85     # ...and re-arm the beep once RPM drops below this %

# Startup checks. Throttle warning (Thr = weapon stick at idle) stays enabled
# (template disableThrottleWarning: 0). Switch warning: every physical switch in
# its normal position -- SE up (safe), SA up (normal direction), the rest up.
SWITCH_WARN = ["SA", "SB", "SC", "SD", "SE", "SF"]   # all must be UP at power-on

# mix line: (destCh0, srcRaw, weight, offset, mltpx, swtch, name)
MIXES = [
    # CH1 steering (Rud), reversed when SA down (L9)
    (0, "I0",  100, 0, "ADD",  "NONE", "Steer"),
    (0, "I0", -100, 0, "REPL", "L9",   "SteerR"),
    # CH2 forward/back (Ele) -- direction set on the bench; flip weight sign if wrong
    (1, "I1",  100, 0, "ADD",  "NONE", "Drive"),
    # CH3 weapon (Thr): off at rest, 50% at mid, 100% at top; fwd/rev gated
    (2, "I2",   50,  50, "REPL", "L7",  "WpnF"),   # forward  (armsafe & not net-reverse)
    (2, "I2",  -50, -50, "REPL", "L8",  "WpnR"),   # reverse  (armsafe & net-reverse)
    # CH5 = ExpressLRS arm (AUX1, crsfArmingMode 0 = "CH5"): follows SE like the old
    # AERO model. The receiver (Kakapo) appears to need ELRS "armed" to drive the
    # weapon. The weapon itself is still gated by the L3 soft-arm latch on CH3.
    (4, "SE",  100, 0, "ADD",  "NONE", "Arm"),
]

# logical switch: (func, def, delay)
LOGIC = [
    ("FUNC_VNEG",  "Thr,%d" % IDLE_THRESH, 0),   # L1 weapon stick idle
    ("FUNC_AND",   "SE2,L1",               0),   # L2 armed AND idle
    ("FUNC_STICKY","L2,!SE2",              0),   # L3 arm-safe latch (set armed+idle, reset disarm)
    ("FUNC_VPOS",  "gv(0),0",              0),   # L4 base polarity reversed (GV1 > 0); YAML
                                                     #    source for GV1 is gv(0) -- "GV1" doesn't parse
    ("FUNC_VPOS",  "SA,-50",               0),   # L5 SA mid/down -> weapon reverse
    ("FUNC_XOR",   "L4,L5",                0),   # L6 net weapon reverse
    ("FUNC_AND",   "L3,!L6",               0),   # L7 weapon FORWARD enabled
    ("FUNC_AND",   "L3,L6",                0),   # L8 weapon REVERSE enabled
    ("FUNC_VPOS",  "SA,50",                0),   # L9 SA down -> steering reverse
    ("FUNC_VNEG",  "%s,%d" % (RXBT, VWARN), VDELAY),  # L10 low-volt warn
    ("FUNC_VNEG",  "%s,%d" % (RXBT, VCRIT), VDELAY),  # L11 low-volt critical
    ("FUNC_AND",   "!SE2,!L1",             0),        # L12 SE safe + weapon stick commanded (caution)
    ("FUNC_AND",   "SE2,!L3",              5),        # L13 arm BLOCKED: SE down but latch not set
                                                      #     (armed into a raised stick); 0.5 s delay so
                                                      #     a normal arm (L3 sets a tick later) can't blip
]

# special function: (swtch, func, def).  Sounds are F-18/RWR themed (build_sounds.py).
CUSTOM_FN = [
    ("ON",   "RGB_LED",          "combat,1,On"),   # gimbal LED rings (combat.lua)
    ("ON",   "VOLUME",           "S2,1"),          # S2 pot = speaker volume
    ("!L3",  "OVERRIDE_CHANNEL", "2,0,1"),         # force CH3 to centre/off unless arm-safe
    ("L3",   "PLAY_TRACK",       "armed,1,1x"),    # weapon armed  -> ALR-67 missile launch x4
    ("!L3",  "PLAY_TRACK",       "disarm,1,1x"),   # weapon safe   -> deedle-deedle
    # Battery alarms SILENCED: the current ESC doesn't send RxBt. L10/L11 stay
    # defined; uncomment these two lines to re-enable once telemetry is fixed.
    # ("L10",  "PLAY_TRACK",       "lowbat,1,1x"),   # low volt      -> "Fuel low" (once)
    # ("L11",  "PLAY_TRACK",       "critbat,1,2"),   # critical volt -> "Bingo!" low, near-constant (every 2 s)
    ("L12",  "PLAY_TRACK",       "caution,1,2"),   # weapon hot while safe -> A320 cavalry x4 (every 2 s)
    ("L13",  "PLAY_TRACK",       "disarm,1,2"),    # arm blocked (stick not idle) -> deedle every 2 s: NOT armed
    ("ON",   "PLAY_SCRIPT",      "rpmmax,1,On"),   # weapon reached max RPM -> double beep (rpmmax.lua)
]
# ============================================================================

def mix(d, src, w, off, m, sw, nm):
    return [" -", "   destCh: %d" % d, '   srcRaw: "%s"' % src, "   carryTrim: 0",
            "   mixWarn: 0", "   mltpx: %s" % m, "   delayPrec: 0", "   speedPrec: 0",
            "   flightModes: 000000000", "   weight: %d" % w, "   offset: %d" % off,
            '   swtch: "%s"' % sw, "   delayUp: 0", "   delayDown: 0", "   speedUp: 0",
            "   speedDown: 0", '   name: "%s"' % nm]

def ls(i, fn, df, dl):
    return ["   %d:" % i, "      func: %s" % fn, '      def: "%s"' % df, '      andsw: "NONE"',
            "      lsPersist: 0", "      lsState: 0", "      delay: %d" % dl, "      duration: 0"]

def cf(i, sw, fn, df):
    return ["   %d:" % i, '      swtch: "%s"' % sw, "      func: %s" % fn, '      def: "%s"' % df]

def _opt(i, typ, key, val):
    return ["                     %d:" % i, "                        type: %s" % typ,
            "                        value: ", "                           %s: %s" % (key, val)]

def _widget(z, name, opts):
    out = ["            %d:" % z, "               widgetName: %s" % name,
           "               widgetData: ", "                  options: "]
    for i, o in enumerate(opts): out += _opt(i, *o)
    return out

def _value(src):   # Value widget: source, colour, shadow off, label/value align left
    return ("Value", [("Source", "source", src), ("Color", "color", "COLIDX1"),
                      ("Bool", "boolValue", 0), ("Unsigned", "unsignedValue", 0),
                      ("Unsigned", "unsignedValue", 0)])

def main_page():
    """Page 1 (Layout4P2B): timer top-left, CH1-3 stacked bottom-left, battery on the right."""
    zones = [("Timer", [("Unsigned", "unsignedValue", 0)]),
             _value("ch(0)"), _value("ch(1)"), _value("ch(2)"), _value(RXBT)]
    out = ["   0:", "      LayoutId: Layout4P2B", "      layoutData: ", "         zones: "]
    for z, (n, o) in enumerate(zones): out += _widget(z, n, o)
    out += ["         options: "]
    for i, v in enumerate((1, 1, 1, 1, 0)):
        out += ["            %d:" % i, "               type: Bool", "               value: ",
                "                  boolValue: %d" % v]
    return out

RPM_SCRIPT = os.path.join(HERE, "sdcard", "SCRIPTS", "FUNCTIONS", "rpmmax.lua")

RPM_LUA = """\
-- rpmmax.lua -- GENERATED by build_model.py; edit RPM_* in its CONFIG, not this file.
-- Special function (ON, Lua script): double beep once when the weapon reaches
-- max RPM, re-armed after it drops back below the re-arm level.
local SENSOR      = "%(sensor)s"
local BEEP_AT     = %(beep)d   -- %(beep_pct)d %% of RPM_MAX %(max)d
local REARM_BELOW = %(rearm)d   -- %(rearm_pct)d %% of RPM_MAX

local ready = true

local function run()
  local rpm = getValue(SENSOR)
  if type(rpm) ~= "number" then return end      -- sensor not discovered yet
  if ready and rpm >= BEEP_AT then
    playTone(2400, 120, 60, PLAY_NOW)
    playTone(3200, 160, 0)
    ready = false
  elseif not ready and rpm < REARM_BELOW then
    ready = true
  end
end

return { run = run, beep_at = BEEP_AT, rearm_below = REARM_BELOW }
"""

def write_rpm_script():
    os.makedirs(os.path.dirname(RPM_SCRIPT), exist_ok=True)
    body = RPM_LUA % dict(sensor=RPM_SENSOR, max=RPM_MAX, beep_pct=RPM_BEEP_PCT,
                          rearm_pct=RPM_REARM_PCT, beep=RPM_MAX * RPM_BEEP_PCT // 100,
                          rearm=RPM_MAX * RPM_REARM_PCT // 100)
    io.open(RPM_SCRIPT, "w", encoding="utf-8", newline="").write(body)
    print("wrote", RPM_SCRIPT)

def switch_warning():
    out = ["switchWarning: "]
    for sw in SWITCH_WARN:
        out += ["   %s:" % sw, "      pos: up"]
    return out

def normalize_custom_switches(lines):
    """SW1-SW6 back to 'normal': no radio group, start OFF (template has them in
    group 1 with SW1 forced ON at startup)."""
    a = lines.index("customSwitches: ")
    for i in range(a + 1, len(lines)):
        l = lines[i]
        if l and l[0].isalpha(): break
        if l.strip().startswith("group:"): lines[i] = "      group: 0"
        elif l.strip().startswith("start:"): lines[i] = "      start: START_OFF"
        elif l.strip().startswith("state:"): lines[i] = "      state: 0"

TIMER = ["timers: ", "   0:", "      start: 0", '      swtch: "L3"', "      value: 0",
         "      mode: START", "      countdownBeep: 0", "      minuteBeep: 0", "      persistent: 0",
         "      countdownStart: 0", "      showElapsed: 0", "      extraHaptic: 0", '      name: "Arm"']

def main():
    lines = io.open(SRC, encoding="utf-8", newline="").read().replace("\r\n", "\n").split("\n")
    def find(pfx):
        for i, l in enumerate(lines):
            if l.startswith(pfx): return i
        return -1

    lines = "\n".join(lines).replace('name: "New Multirotor"', 'name: "%s"' % NAME, 1).split("\n")

    # mixData
    md = ["mixData: "]
    for m in MIXES: md += mix(*m)
    lines[find("mixData:"):find("expoData:")] = md

    # logicalSw + customFn inserted before flightModeData (template has neither)
    block = ["logicalSw: "]
    for i, L in enumerate(LOGIC): block += ls(i, *L)
    block += ["customFn: "]
    for i, c in enumerate(CUSTOM_FN): block += cf(i, *c)
    anchor = find("flightModeData:")
    if anchor == -1: anchor = find("moduleData:")
    lines[anchor:anchor] = block

    # home screen page 1 (replace template page 0, keep the rest) + armed-time timer
    a = find("screenData:") + 1
    b = next(i for i in range(a + 1, len(lines)) if lines[i] == "   1:")
    lines[a:b] = main_page()
    t = find("telemetryProtocol:")
    lines[t:t] = TIMER
    assert find("switchWarning:") == -1, "template already has switchWarning"
    r = find("rssiSource:")
    lines[r:r] = switch_warning()
    normalize_custom_switches(lines)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    io.open(OUT, "w", encoding="utf-8", newline="").write("\n".join(lines))
    print("wrote", OUT, "(%d lines)" % len(lines))
    write_rpm_script()

if __name__ == "__main__":
    main()
