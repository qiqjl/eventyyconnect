import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class ClassicView extends FaceBase {

    private const MONTHS = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN",
        "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"] as Array<String>;

    private var _valueFont as FontType;
    private var _labelFont as FontType;

    function initialize() {
        FaceBase.initialize();
        _valueFont = WatchUi.loadResource(Rez.Fonts.Value) as FontType;
        _labelFont = WatchUi.loadResource(Rez.Fonts.Label) as FontType;
    }

    protected function drawFull(dc as Dc, clock as System.ClockTime) as Void {
        var ivory = pick(0xE9E4D8, 0xFFFFFF);
        var gray = pick(0x9A9CA1, 0xAAAAAA);
        var red = pick(0xE2574C, 0xFF5555);
        var gold = pick(0xD9A441, 0xFFAA00);
        var center = Graphics.TEXT_JUSTIFY_CENTER;

        drawMarkers(dc, ivory, pick(0x5B5F66, 0x555555));

        var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        text(dc, 326, 202, _labelFont, red, DAYS[(today.day_of_week as Number) - 1], center);
        text(dc, 326, 228, _valueFont, ivory, today.day.format("%d"), center);
        text(dc, 326, 254, _labelFont, gray, MONTHS[(today.month as Number) - 1], center);

        text(dc, 227, 110, _valueFont, ivory, stepText(ActivityMonitor.getInfo().steps), center);
        text(dc, 227, 137, _labelFont, gray, "STEPS", center);

        // Heart rate runs from 40 to 200 bpm, VO2 max from 20 to 70.
        var hr = heartRate();
        drawDial(dc, 128, 227, hr, 40, 200, "BPM", ivory, gray, red);
        var vo2 = vo2Max();
        drawDial(dc, 227, 326, vo2, 20, 70, "VO2", ivory, gray, gold);

        var hourAngle = (clock.hour % 12 + clock.min / 60.0) * Math.PI / 6;
        var minuteAngle = clock.min * Math.PI / 30;
        drawHand(dc, hourAngle, 122, 15, ivory);
        drawHand(dc, minuteAngle, 184, 14, ivory);

        dc.setColor(red, Graphics.COLOR_TRANSPARENT);
        if (!_sleeping) {
            bar(dc, clock.sec * Math.PI / 30, -40, 200, 3, false);
        }
        dc.fillCircle(u(227), u(227), u(9));
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(u(227), u(227), u(3.5));
    }

    // Outlined hands and four small dots, all dim.
    protected function drawAlwaysOn(dc as Dc, clock as System.ClockTime) as Void {
        dc.setColor(0x777777, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 4; i++) {
            // The dots move in and out a little so no pixel stays lit.
            var r = 196 + (clock.min % 4) * 6;
            var angle = i * Math.PI / 2;
            dc.fillCircle(u(227 + r * Math.sin(angle)), u(227 - r * Math.cos(angle)), u(3));
        }
        drawHand(dc, (clock.hour % 12 + clock.min / 60.0) * Math.PI / 6, 122, 15, 0x999999);
        drawHand(dc, clock.min * Math.PI / 30, 184, 14, 0x999999);
    }

    private function drawMarkers(dc as Dc, major as Number, minor as Number) as Void {
        for (var i = 0; i < 60; i++) {
            var angle = i * Math.PI / 30;
            if (i % 5 != 0) {
                dc.setColor(minor, Graphics.COLOR_TRANSPARENT);
                bar(dc, angle, 211, 218, 2.5, false);
            } else {
                dc.setColor(major, Graphics.COLOR_TRANSPARENT);
                var quarter = i % 15 == 0;
                bar(dc, angle, quarter ? 182 : 188, 218, quarter ? 9 : 5, false);
            }
        }
    }

    private function drawDial(dc as Dc, x as Number, y as Number, value as Number?,
            low as Number, high as Number, label as String,
            ivory as Number, gray as Number, color as Number) as Void {
        var pen = u(4).toNumber();
        dc.setPenWidth(pen < 2 ? 2 : pen);
        dc.setColor(pick(0x2C2E34, 0x555555), Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(u(x), u(y), u(45));
        if (value != null) {
            var degrees = ((value - low) * 360.0 / (high - low)).toNumber();
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            if (degrees >= 360) {
                dc.drawCircle(u(x), u(y), u(45));
            } else if (degrees > 0) {
                // Garmin angles run counter-clockwise from 3 o'clock.
                dc.drawArc(u(x), u(y), u(45), Graphics.ARC_CLOCKWISE, 90, (450 - degrees) % 360);
            }
        }
        dc.setPenWidth(1);
        text(dc, x, y - 7, _valueFont, ivory, orDashes(value), Graphics.TEXT_JUSTIFY_CENTER);
        text(dc, x, y + 18, _labelFont, gray, label, Graphics.TEXT_JUSTIFY_CENTER);
    }

    // A thin stem, then a wide outlined blade.
    private function drawHand(dc as Dc, angle as Decimal, length as Number, width as Number, color as Number) as Void {
        // A black edge keeps the hand readable where it crosses a dial.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        bar(dc, angle, 34, length, width + 5, true);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        bar(dc, angle, 0, 36, 5, false);
        bar(dc, angle, 34, length, width, true);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        bar(dc, angle, 40, length - 6, width - 8, true);
    }

    // A straight bar along a clock angle, from radius r1 to r2.
    private function bar(dc as Dc, angle as Decimal, r1 as Numeric, r2 as Numeric, width as Numeric, round as Boolean) as Void {
        var sin = Math.sin(angle);
        var cos = Math.cos(angle);
        var half = width / 2.0;
        var x1 = 227 + r1 * sin;
        var y1 = 227 - r1 * cos;
        var x2 = 227 + r2 * sin;
        var y2 = 227 - r2 * cos;
        dc.fillPolygon([
            [u(x1 - half * cos), u(y1 - half * sin)],
            [u(x1 + half * cos), u(y1 + half * sin)],
            [u(x2 + half * cos), u(y2 + half * sin)],
            [u(x2 - half * cos), u(y2 - half * sin)]
        ]);
        if (round) {
            dc.fillCircle(u(x1), u(y1), u(half));
            dc.fillCircle(u(x2), u(y2), u(half));
        }
    }

    private function stepText(steps as Number?) as String {
        if (steps == null) {
            return "--";
        }
        if (steps < 1000) {
            return steps.toString();
        }
        return (steps / 1000).toNumber().toString() + "," + (steps % 1000).format("%03d");
    }
}
