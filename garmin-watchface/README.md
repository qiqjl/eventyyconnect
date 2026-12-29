# Orbit – Garmin watch face

Digital time with a step-goal ring, date, heart rate, battery, step count
and VO2 max (running, or cycling if there is no running value).
A white dot circles the ring to mark seconds while the watch is awake. On AMOLED
watches the always-on view is a small dim time that moves every minute.

`preview.png` is a mock-up; fonts differ on a real watch.

## Build and install

1. Install the Garmin Connect IQ SDK Manager. Use it to download an SDK and your watch's device files.
2. Install the "Monkey C" extension in VS Code and open this folder.
3. Run "Monkey C: Generate a Developer Key" once.
4. Run "Monkey C: Build for Device" and choose your watch.
5. Connect the watch by USB and copy the `.prg` file to `GARMIN/APPS`.

Or from a terminal:

    monkeyc -d fenix7 -f monkey.jungle -o bin/orbit.prg -y /path/to/developer_key

If your watch is not listed in `manifest.xml`, add its device id there.
The layout is designed for round screens.

## Customize

- Accent color: the `AccentColor` setting. Its default is in `resources/settings/properties.xml`
  (0 cyan, 1 orange, 2 green, 3 pink).
- Layout: `source/OrbitView.mc`. Positions are fractions of the screen size.
