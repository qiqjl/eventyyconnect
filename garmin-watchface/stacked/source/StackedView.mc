import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class StackedView extends FaceBase {

    // Own names, because the font only has A-Z and the system's are translated.
    private const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;

    private var _timeFont as FontType;
    private var _valueFont as FontType;
    private var _labelFont as FontType;

    function initialize() {
        FaceBase.initialize();
        _timeFont = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _valueFont = WatchUi.loadResource(Rez.Fonts.Value) as FontType;
        _labelFont = WatchUi.loadResource(Rez.Fonts.Label) as FontType;
    }

    protected function drawFull(dc as Dc, clock as System.ClockTime) as Void {
        drawTime(dc, clock, 0, 0, Graphics.COLOR_WHITE, pick(0xFF6A3D, 0xFF5500));

        dc.setColor(pick(0x2C2C30, 0x555555), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(u(288), u(92), u(2) < 1 ? 1 : u(2), u(270));

        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        drawStat(dc, 0, DAYS[(today.day_of_week as Number) - 1], today.day.format("%d"));
        drawStat(dc, 1, "BPM", orDashes(heartRate()));
        drawStat(dc, 2, "VO2", orDashes(vo2Max()));
        drawStat(dc, 3, "STEPS", stepText(ActivityMonitor.getInfo().steps));
    }

    // Dim time only, moved every minute.
    protected function drawAlwaysOn(dc as Dc, clock as System.ClockTime) as Void {
        var dx = 47 + (clock.min % 5 - 2) * 9;
        var dy = (clock.min % 7 - 3) * 5;
        drawTime(dc, clock, dx, dy, 0x777777, 0x7A331D);
    }

    private function drawTime(dc as Dc, clock as System.ClockTime, dx as Number, dy as Number,
            hourColor as Number, minuteColor as Number) as Void {
        var hour = clock.hour;
        var is24Hour = System.getDeviceSettings().is24Hour;
        if (!is24Hour) {
            hour = hour % 12 == 0 ? 12 : hour % 12;
        }
        var center = Graphics.TEXT_JUSTIFY_CENTER;
        text(dc, 180 + dx, 140 + dy, _timeFont, hourColor, hour.format(is24Hour ? "%02d" : "%d"), center);
        text(dc, 180 + dx, 314 + dy, _timeFont, minuteColor, clock.min.format("%02d"), center);
    }

    private function drawStat(dc as Dc, row as Number, label as String, value as String) as Void {
        var y = 105 + row * 70;
        text(dc, 308, y, _labelFont, pick(0x8B8B92, 0xAAAAAA), label, Graphics.TEXT_JUSTIFY_LEFT);
        text(dc, 308, y + 28, _valueFont, Graphics.COLOR_WHITE, value, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function stepText(steps as Number?) as String {
        if (steps == null || steps < 1000) {
            return orDashes(steps);
        }
        return (steps / 1000.0).format("%.1f") + "k";
    }
}
