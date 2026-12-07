# Seeed XIAO ESP32-S3 + Wio-SX1262

## Battery voltage

The XIAO ESP32-S3 has no battery sense, so `battery` reads 0 mV out of the box. The overlay reads it on
**D0 (GPIO1, ADC1 channel 0)** through an external 2:1 divider.

Wiring (all on the XIAO's own pads, back side):

```
BAT+ ──[ 4.7k ]──┬──[ 4.7k ]── BAT-
                 └── D0
```

- BAT+ / BAT- are the two battery pads next to the USB-C port (BAT- is the upper one with USB up).
- The Wio-SX1262 B2B kit does not route its header holes (D5, GND, ...) to the XIAO pads. Solder the divider
  to the XIAO pads, not to the Wio.
- The midpoint goes to D0. D5 (GPIO6) was tried first and sat near 3.2 V on the bench unit even with the
  divider midpoint at 1.9 V, so it is not used.

Check with `get z.info` (the `battery` field refreshes every 10 s).

## Calibration

The default multiplier is `8890`. The nominal value is 8800 (1100 mV reference x 4 gain x 2). Resistor and
ADC tolerance move it by about 1%, so calibrate your own unit against a multimeter:

```
set adc.multiplier 8800
get z.info
set adc.multiplier <8800 x multimeter_mV / reported_mV>
```

or `set adc.multiplier target <mv>` where the CLI supports it. A saved multiplier survives reboots and
firmware updates; `set adc.multiplier 0` returns to the default in the build.

## Tested

One XIAO ESP32-S3 + Wio-SX1262 (B2B kit), repeater build, USB-powered and on a LiPo cell: 4022 mV measured,
4026 mV reported with 8890. Not tested on other units or with a different divider.
