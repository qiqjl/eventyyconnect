# Garmin watch faces

Two watch faces for round Garmin watches, each its own app:

- `classic/`: analog hands, with steps, full date, heart rate and VO2 max.
- `stacked/`: large hours over minutes, with date, heart rate, VO2 max and steps.

On AMOLED watches the always-on view is dimmed and only shows the time.
VO2 max is the running value, or cycling if there is no running value.

`preview.png` shows the real drawing code and fonts run through a browser
stand-in for the watch. It is not a Garmin simulator screenshot.

## Build and install

1. Install the Garmin Connect IQ SDK Manager. Use it to download an SDK and your watch's device files.
2. Install the "Monkey C" extension in VS Code and run "Monkey C: Generate a Developer Key" once.
3. Open the `classic` or `stacked` folder (keep `shared` next to it).
4. Run "Monkey C: Build for Device" and choose your watch.
5. Connect the watch by USB and copy the `.prg` file to `GARMIN/APPS`.

Or from a terminal, inside `classic` or `stacked`:

    monkeyc -d fenix847mm -f monkey.jungle -o bin/face.prg -y /path/to/developer_key

If your watch is not listed in `manifest.xml`, add its device id there.

## Change the design

- Colors and layout: `classic/source/ClassicView.mc` and `stacked/source/StackedView.mc`.
  Coordinates are for a 454 px screen and scale to the others.
- Fonts: edit `tools/make_fonts.py` and run it to regenerate the bitmap fonts.
  Jost and Barlow Condensed are under the SIL Open Font License (see `tools/fonts`).
