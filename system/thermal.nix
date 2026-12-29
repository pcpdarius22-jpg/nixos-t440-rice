# Fan curve for the ThinkPad T440.
#
# The T440 firmware starts the fan at about 50 °C. macOS does not: it keeps the
# fan at its slowest speed until about 60 °C and only then ramps up. The measured
# Apple firmware curve is:
#
#   55 °C ~1130 rpm   60 °C ~1160 rpm   64 °C ~1374 rpm
#   67 °C ~1782 rpm   70 °C ~2298 rpm   71 °C+ ~2510 rpm
#
# The T440 fan has 8 fixed steps (0-7), so the Apple percentages cannot be copied
# as exact RPM. The curve below copies the shape: quiet until 60 °C, small steps
# up to 70 °C, and full speed only far above it. The hysteresis (LOW below HIGH)
# stops the fan from cycling on and off.
#
# macOS moves the fan speed by small amounts all the time. The T440 cannot do
# that: its fan has 8 fixed steps and no slow PWM control. Each step is a jump,
# and step 1 is already audible. So the curve below keeps the fan OFF up to
# 60 °C, like a Mac at rest, and puts each jump as far apart as it can.
#
# thinkfan steps a level up at its upper limit and down at its lower limit. Step
# 0 `[ 0 0 60 ]` stops the fan at 60 °C and starts it again below 55 °C, so the
# 5 °C gap is the hysteresis. The fan then runs on step 1 in the 60-68 °C band.
#
# Do not make the bands narrow: a short CPU spike (a browser tab, a desktop
# animation) would then move the fan up and down all the time. Wide bands mean
# fewer, calmer changes. The steps above 70 °C are close together on purpose:
# there the machine needs the air.
#
# If thinkfan fails, the fan stays in firmware automatic mode. That is the safe
# default, not a brick.
{ ... }:

{
  services.thinkfan = {
    enable = true;

    # CPU package temperature. "coretemp" is the Intel hwmon driver; it exists
    # on every Haswell laptop. thinkfan 2.0 needs `indices` here: without it the
    # path is treated as one temperature file, and a hwmon directory cannot be
    # read. Index 1 is temp1_input, the CPU package sensor.
    sensors = [
      {
        type = "hwmon";
        query = "/sys/class/hwmon";
        name = "coretemp";
        indices = [ 1 ];
      }
    ];

    # thinkpad_acpi fan interface. The NixOS module sets fan_control=1 itself.
    fans = [
      {
        type = "tpacpi";
        query = "/proc/acpi/ibm/fan";
      }
    ];

    # [level, drop-down temperature, step-up temperature]
    levels = [
      [ 0 0 60 ]                     # fan off up to 60 °C, as a Mac at rest
      [ 1 55 68 ]                    # the quiet band of Apple's curve
      [ 2 65 71 ]
      [ 3 68 74 ]
      [ 4 71 78 ]
      [ 5 74 82 ]
      [ 6 77 86 ]
      [ 7 81 90 ]                    # step 7: fastest fixed step (rpm untested)
      [ "level full-speed" 89 32767 ] # above 89 °C, ignore the step table
    ];
  };
}
