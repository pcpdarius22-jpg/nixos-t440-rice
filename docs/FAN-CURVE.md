# Fan curve, checked against thinkfan 2.0.0

nixos-26.11 packages thinkfan 2.0.0 (`pkgs/by-name/th/thinkfan`). The config in
`system/thermal.nix` was checked against that version, in its source:

- The NixOS module turns the options into a YAML file with three top-level
  keys: `sensors`, `fans`, `levels`.
- thinkfan 2.0.0 accepts `hwmon` with `name` and `indices`. `indices` is needed:
  without it the hwmon path is read as one temperature file, and a hwmon
  directory cannot be read. Index 1 is `temp1_input`, the CPU package.
- Levels in the short form `[level, lower, upper]` are valid. A string level is
  limited to `level auto`, `level full-speed` and `level disengaged`.
- thinkfan 2.0.0 rejects a level whose lower limit is above the previous level's
  upper limit, and rejects `lower >= upper` inside one level. The shipped table
  overlaps every step, so it passes.
- thinkpad_acpi limits the highest numeric step to 0-7 or 127;
  `level full-speed` is accepted as the top entry.
- The module writes `options thinkpad_acpi experimental=1 fan_control=1`
  itself, so this file does not need to.

This page is a record of the check, not a copy of the machine config. The real
file is generated in the Nix store.

## The generated YAML

```yaml
fans:
  - tpacpi: /proc/acpi/ibm/fan
levels:
  - [0, 0, 60]
  - [1, 55, 68]
  - [2, 65, 71]
  - [3, 68, 74]
  - [4, 71, 78]
  - [5, 74, 82]
  - [6, 77, 86]
  - [7, 81, 90]
  - ["level full-speed", 89, 32767]
sensors:
  - hwmon: /sys/class/hwmon
    name: coretemp
    indices: [1]
```

## Why the fan stops when the machine is cool

The fan is off while the machine is cool, up to 60 °C, as a Mac at rest. macOS
keeps its fan at the slowest speed instead, but that speed is about 1130 rpm and
silent. The first running step of the T440 fan is much louder, so an always-on
fan would be a downgrade in noise.

thinkfan 2.0.0 steps a level **up** at that level's upper limit and **down** at
its lower limit. The first running step is `[1, 55, 68]`, so the fan starts at
60 °C (the upper limit of step 0) and stops again below 55 °C (the lower limit of
step 1). The 5 °C gap is the hysteresis.

The bands are wide on purpose. A short CPU spike must not move the fan up and
down. The fan goes up at 60, 68, 71, 74, 78, 82, 86 and 90 °C, and comes down at
55, 65, 68, 71, 74, 77, 81 and 89 °C. Above 71 °C the bands get narrow: there the
machine needs the air.

A T440 fan has 8 fixed steps and no slow PWM control, so the speed cannot rise as
smoothly as a Mac fan. Each step is a jump.

If you want the Mac behaviour anyway, change the first running step to
`[ 1 0 68 ]`. The fan then never stops, and it stays at step 1 until 68 °C.

## What was not tested

The config was checked against the thinkfan 2.0.0 source. It was not run on the
laptop: this build machine has no ThinkPad fan device and thinkfan logs to
syslog. Real fan behaviour is verified on the laptop with the `== Fan ==` section
of `system-doctor`.
