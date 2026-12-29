import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.UserProfile;
import Toybox.WatchUi;

// Sleep handling, sensor values and drawing helpers used by both faces.
// Coordinates are written for a 454 px screen and scaled with u().
class FaceBase extends WatchUi.WatchFace {

    // Own names, because the font only has A-Z and the system's are translated.
    protected const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;

    protected var _sleeping as Boolean = false;
    protected var _amoled as Boolean = false;
    protected var _scale as Float = 1.0;

    function initialize() {
        WatchFace.initialize();
        var settings = System.getDeviceSettings();
        _amoled = (settings has :requiresBurnInProtection) && settings.requiresBurnInProtection;
    }

    function onLayout(dc as Dc) as Void {
        _scale = dc.getWidth() / 454.0;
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
        var clock = System.getClockTime();
        if (_sleeping && _amoled) {
            drawAlwaysOn(dc, clock);
        } else {
            drawFull(dc, clock);
        }
    }

    protected function drawFull(dc as Dc, clock as System.ClockTime) as Void {
    }

    protected function drawAlwaysOn(dc as Dc, clock as System.ClockTime) as Void {
    }

    protected function u(value as Numeric) as Float {
        return (value * _scale).toFloat();
    }

    // Full color on AMOLED, nearest 64-color match on other screens.
    protected function pick(amoled as Number, mip as Number) as Number {
        return _amoled ? amoled : mip;
    }

    protected function text(dc as Dc, x as Numeric, y as Numeric, font as FontType,
            color as Number, value as String, justify as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(u(x), u(y), font, value, justify | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    protected function orDashes(value as Number?) as String {
        return value == null ? "--" : value.toString();
    }

    // Live reading if there is one, otherwise the latest stored sample.
    protected function heartRate() as Number? {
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
    protected function vo2Max() as Number? {
        var profile = UserProfile.getProfile();
        if (profile.vo2maxRunning != null) {
            return profile.vo2maxRunning;
        }
        return profile.vo2maxCycling;
    }
}
