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
# The fan is fully stopped below 55 °C. thinkfan steps a level up at its upper
# limit and down at its lower limit, so step 1 `[ 1 50 62 ]` starts the fan at
# 55 °C (upper limit of step 0) and stops it again below 50 °C. The 5 °C gap is
# the hysteresis. macOS keeps its fan at the slowest speed instead, but that
# speed is about 1130 rpm and silent. The first running step of the T440 fan is
# far louder, so an always-on fan would be a downgrade. The firmware also stops
# this fan when the machine is cool, so stopping is inside its own behaviour.
# 55 °C is 5 °C earlier than the Mac step at 60 °C, as margin.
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
      [ 0 0 55 ]                     # fan off while cool
      [ 1 50 62 ]                    # Apple's "quiet until 60" band
      [ 2 58 66 ]
      [ 3 63 70 ]
      [ 4 66 73 ]
      [ 5 69 77 ]
      [ 6 72 81 ]
      [ 7 76 86 ]                    # step 7: fastest fixed step (rpm untested)
      [ "level full-speed" 85 32767 ] # above 85 °C, ignore the step table
    ];
  };
}
