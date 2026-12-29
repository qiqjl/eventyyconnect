import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.WatchUi;

class OrbitView extends WatchUi.WatchFace {

    // All colors use 00/55/AA/FF channels so they are exact on 64-color MIP screens.
    private const ACCENTS = [0x00FFFF, 0xFFAA00, 0x55FF00, 0xFF55AA] as Array<Number>;

    private var _sleeping as Boolean = false;

    function initialize() {
        WatchFace.initialize();
    }

    function onEnterSleep() as Void {
        _sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _sleeping = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        var settings = System.getDeviceSettings();
        var clock = System.getClockTime();

        if (_sleeping && (settings has :requiresBurnInProtection) && settings.requiresBurnInProtection) {
            drawAlwaysOn(dc, clock, settings.is24Hour);
        } else {
            drawFull(dc, clock, settings.is24Hour);
        }
    }

    private function drawFull(dc as Dc, clock as System.ClockTime, is24Hour as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var accent = accentColor();
        var info = ActivityMonitor.getInfo();
        var steps = info.steps;
        var goal = info.stepGoal;

        drawRing(dc, steps, goal, accent);
        if (!_sleeping) {
            drawSecondDot(dc, clock.sec);
        }

        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        drawCentered(dc, w / 2, h * 0.21, Graphics.FONT_TINY, dateText());

        drawTime(dc, clock, is24Hour, w / 2, h * 0.45, w * 0.74, Graphics.COLOR_WHITE, accent);

        // Heart rate on the left, battery on the right.
        var rowY = h * 0.67;
        var icon = w * 0.032;
        var hr = heartRate();
        drawHeart(dc, w * 0.27, rowY, icon);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        drawLeft(dc, w * 0.33, rowY, hr == null ? "--" : hr.toString());

        var battery = System.getSystemStats().battery;
        drawBattery(dc, w * 0.55, rowY, icon, battery);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        drawLeft(dc, w * 0.63, rowY, battery.format("%d") + "%");

        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        drawCentered(dc, w / 2, h * 0.765, Graphics.FONT_XTINY,
            (steps == null ? "--" : steps.toString()) + " steps");

        var vo2 = vo2Max();
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        drawCentered(dc, w / 2, h * 0.855, Graphics.FONT_XTINY,
            "VO2max " + (vo2 == null ? "--" : vo2.toString()));
    }

    // AMOLED always-on: small dim time only, moved every minute to avoid burn-in.
    private function drawAlwaysOn(dc as Dc, clock as System.ClockTime, is24Hour as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var dx = ((clock.min % 5) - 2) * w * 0.03;
        var dy = ((clock.min % 7) - 3) * h * 0.03;
        drawTime(dc, clock, is24Hour, w / 2 + dx, h / 2 + dy, w * 0.5, 0xAAAAAA, 0x555555);
    }

    // Hours and minutes in two colors, in the largest number font that fits maxWidth.
    private function drawTime(dc as Dc, clock as System.ClockTime, is24Hour as Boolean,
            cx as Numeric, cy as Numeric, maxWidth as Numeric,
            hourColor as Number, minuteColor as Number) as Void {
        var hour = clock.hour;
        if (!is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        var hourText = hour.format(is24Hour ? "%02d" : "%d");
        var minuteText = clock.min.format("%02d");

        var gap = dc.getWidth() * 0.03;
        var fonts = [
            Graphics.FONT_NUMBER_THAI_HOT,
            Graphics.FONT_NUMBER_HOT,
            Graphics.FONT_NUMBER_MEDIUM,
            Graphics.FONT_NUMBER_MILD
        ] as Array<FontDefinition>;
        var font = fonts[fonts.size() - 1];
        for (var i = 0; i < fonts.size(); i++) {
            // Measure the widest case so the size does not change through the day.
            if (dc.getTextWidthInPixels("0000", fonts[i]) + gap <= maxWidth) {
                font = fonts[i];
                break;
            }
        }

        var hourWidth = dc.getTextWidthInPixels(hourText, font);
        var minuteWidth = dc.getTextWidthInPixels(minuteText, font);
        var x = cx - (hourWidth + gap + minuteWidth) / 2;
        var justify = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(hourColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, cy, font, hourText, justify);
        dc.setColor(minuteColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + hourWidth + gap, cy, font, minuteText, justify);
    }

    // Step progress, clockwise from 12 o'clock.
    private function drawRing(dc as Dc, steps as Number?, goal as Number?, accent as Number) as Void {
        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var r = ringRadius(dc);

        dc.setPenWidth(penWidth(dc));
        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, r);

        if (steps != null && goal != null && goal > 0) {
            var degrees = (steps.toFloat() / goal * 360).toNumber();
            dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
            if (degrees >= 360) {
                dc.drawCircle(cx, cy, r);
            } else if (degrees > 0) {
                // Garmin angles run counter-clockwise from 3 o'clock.
                dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, 90, (450 - degrees) % 360);
            }
        }
        dc.setPenWidth(1);
    }

    private function drawSecondDot(dc as Dc, sec as Number) as Void {
        var angle = sec * Math.PI / 30;
        var r = ringRadius(dc);
        var x = dc.getWidth() / 2 + r * Math.sin(angle);
        var y = dc.getHeight() / 2 - r * Math.cos(angle);
        var size = penWidth(dc);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, size * 1.4);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, size * 0.9);
    }

    private function drawHeart(dc as Dc, x as Numeric, y as Numeric, s as Float) as Void {
        dc.setColor(0xFF0055, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - s * 0.5, y - s * 0.3, s * 0.58);
        dc.fillCircle(x + s * 0.5, y - s * 0.3, s * 0.58);
        dc.fillPolygon([[x - s, y], [x + s, y], [x, y + s * 1.1]] as Array<Point2D>);
    }

    private function drawBattery(dc as Dc, x as Numeric, y as Numeric, s as Float, percent as Float) as Void {
        var bodyW = s * 2;
        var bodyH = s * 1.2;
        var top = y - bodyH / 2;
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(x, top, bodyW, bodyH);
        dc.fillRectangle(x + bodyW, y - s * 0.25, s * 0.25, s * 0.5);
        dc.setColor(percent <= 20 ? 0xFF0000 : 0x55FF00, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x + 2, top + 2, (bodyW - 4) * percent / 100, bodyH - 4);
    }

    private function drawCentered(dc as Dc, x as Numeric, y as Numeric, font as FontDefinition, text as String) as Void {
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawLeft(dc as Dc, x as Numeric, y as Numeric, text as String) as Void {
        dc.drawText(x, y, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function penWidth(dc as Dc) as Number {
        return (dc.getWidth() * 0.022).toNumber();
    }

    private function ringRadius(dc as Dc) as Number {
        return dc.getWidth() / 2 - penWidth(dc) * 2;
    }

    private function dateText() as String {
        var now = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        return Lang.format("$1$ $2$ $3$", [now.day_of_week, now.day, now.month]);
    }

    // Live reading if there is one, otherwise the latest stored sample.
    private function heartRate() as Number? {
        var activity = Activity.getActivityInfo();
        if (activity != null && activity.currentHeartRate != null) {
            return activity.currentHeartRate;
        }
        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample != null && sample.heartRate != null
                && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
            return sample.heartRate;
        }
        return null;
    }

    // Running VO2 max, or cycling if there is no running estimate yet.
    private function vo2Max() as Number? {
        var profile = UserProfile.getProfile();
        if (profile.vo2maxRunning != null) {
            return profile.vo2maxRunning;
        }
        return profile.vo2maxCycling;
    }

    private function accentColor() as Number {
        var index = Application.Properties.getValue("AccentColor");
        if (index instanceof Number && index >= 0 && index < ACCENTS.size()) {
            return ACCENTS[index];
        }
        return ACCENTS[0];
    }
}
