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
  - [0, 0, 55]
  - [1, 50, 62]
  - [2, 58, 66]
  - [3, 63, 70]
  - [4, 66, 73]
  - [5, 69, 77]
  - [6, 72, 81]
  - [7, 76, 86]
  - ["level full-speed", 85, 32767]
sensors:
  - hwmon: /sys/class/hwmon
    name: coretemp
    indices: [1]
```

## Why the fan stops when the machine is cool

The fan is off while the machine is cool, as the T440 firmware does. macOS keeps
its fan at the slowest speed instead, but that speed is about 1130 rpm and
silent. The first running step of the T440 fan is much louder, so an always-on
fan would be a downgrade in noise.

thinkfan 2.0.0 steps a level **up** at that level's upper limit and **down** at
its lower limit. The first running step is `[1, 50, 62]`, so the fan starts at
55 °C (the upper limit of step 0) and stops again below 50 °C (the lower limit of
step 1). The 5 °C gap is the hysteresis.

55 °C is 5 °C earlier than the macOS step at 60 °C, to keep margin for a fan that
cannot run slowly. The same rule sets the other steps: the fan goes up at 62, 66,
70, 73, 77, 81 and 86 °C, and comes down at 58, 63, 66, 69, 72, 76 and 85 °C.

If you want the Mac behaviour anyway, change the first running step to
`[ 1 0 62 ]`. The fan then never stops, and it stays at step 1 until 62 °C.

## What was not tested

The config was checked against the thinkfan 2.0.0 source. It was not run on the
laptop: this build machine has no ThinkPad fan device and thinkfan logs to
syslog. Real fan behaviour is verified on the laptop with the `== Fan ==` section
of `system-doctor`.
