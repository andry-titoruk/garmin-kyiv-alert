import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class FaceView extends WatchUi.WatchFace {
    private var _time as FontType;
    private var _mid as FontType;
    private var _text as FontType;
    private var _small as FontType;
    private var _sleep as Boolean = false;
    private var _scene as BufferedBitmapReference?;
    private var _bufferReady as Boolean = false;
    private var _dirty as Boolean = true;
    private var _minute as Number = -1;
    private var _clock as String = "";
    private var _date as String = "";
    private var _data as Dictionary? = null;
    private var _alert as Number = 0;
    private var _sun as Array = [0.0, true, 0.0];
    private var _moon as Float = 0.0;
    private var _met as Boolean = false;

    function initialize() {
        WatchFace.initialize();
        _time = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _mid = WatchUi.loadResource(Rez.Fonts.Mid) as FontType;
        _text = WatchUi.loadResource(Rez.Fonts.Text) as FontType;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
    }

    function onEnterSleep() as Void { _sleep = true; WatchUi.requestUpdate(); }
    function onExitSleep() as Void { _sleep = false; WatchUi.requestUpdate(); }

    private function reached(v as Number?, goal as Number?) as Boolean {
        return v != null && goal != null && goal > 0 && v >= goal;
    }

    // Кроки або поверхи. Опівночі лічильник скидається, тому до світанку діє вчорашній результат.
    private function goalMet(am as ActivityMonitor.Info, hour as Number, day as Boolean) as Boolean {
        if (reached(am.steps, am.stepGoal) || reached(am.floorsClimbed, am.floorsClimbedGoal)) { return true; }
        if (day || hour >= 12) { return false; }
        var h = ActivityMonitor.getHistory();
        if (h.size() == 0) { return false; }
        var start = h[0].startOfDay;
        if (start == null || Time.today().value() - start.value() > 100000) { return false; }
        return reached(h[0].steps, h[0].stepGoal) || reached(h[0].floorsClimbed, h[0].floorsClimbedGoal);
    }

    private function pulse() as String {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) { return info.currentHeartRate.toString(); }
        var s = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (s != null && s.heartRate != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) { return s.heartRate.toString(); }
        return "--";
    }

    function onUpdate(dc as Dc) as Void {
        dc.clearClip();
        if (_sleep) {
            // Екран у спокої повністю чорний
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            return;
        }
        var clock = System.getClockTime();
        var minute = clock.hour * 60 + clock.min;
        if (_dirty || minute != _minute) {
            _dirty = false;
            _minute = minute;
            _bufferReady = false;
            prepare(clock);
        }
        dc.setAntiAlias(true);
        background(dc);
        if (_alert >= 3) { return; }

        var am = ActivityMonitor.getInfo();
        var steps = am.steps != null ? am.steps : 0;
        var goal = am.stepGoal != null && am.stepGoal > 0 ? am.stepGoal : 10000;
        Scene.ring(dc, steps.toFloat() / goal);
        Scene.live(dc, pulse(), steps.toString(), System.getSystemStats().battery.toNumber(), _text, _small);
    }

    // Нові дані з фону: перечитати сховище під час наступного кадру
    function invalidate() as Void { _dirty = true; }

    // Усе, що змінюється не частіше ніж раз на хвилину
    private function prepare(clock as System.ClockTime) as Void {
        var now = Time.now();
        var g = Gregorian.info(now, Time.FORMAT_SHORT);
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) { hour = hour % 12 == 0 ? 12 : hour % 12; }
        _clock = hour.format("%02d") + ":" + clock.min.format("%02d");
        var days = ["нд", "пн", "вт", "ср", "чт", "пт", "сб"];
        var months = ["січня", "лютого", "березня", "квітня", "травня", "червня", "липня", "серпня", "вересня", "жовтня", "листопада", "грудня"];
        _date = days[(g.day_of_week as Number) - 1] + ", " + g.day + " " + months[(g.month as Number) - 1];
        _data = AlertState.load();
        _alert = AlertState.code(_data);
        _sun = Solar.state(now.value());
        _moon = Solar.moon(now.value());
        _met = goalMet(ActivityMonitor.getInfo(), clock.hour, _sun[1] as Boolean);
    }

    private function paint(dc as Dc) as Void {
        if (_alert >= 3) {
            AlertDraw.screen(dc, _clock, _data, false, _mid, _text, _small);
            return;
        }
        Scene.draw(dc, _sun, _moon, _met);
        Scene.fixed(dc, _clock, _date, _alert, AlertState.region(_data, 0), _time, _text, _small);
    }

    // Панорама або мапа тривоги зберігається в буфері, щоб берегти батарею
    private function background(dc as Dc) as Void {
        var bmp = _scene != null ? _scene.get() as BufferedBitmap? : null;
        if (bmp == null) {
            _scene = Graphics.createBufferedBitmap({ :width => 454, :height => 454 });
            bmp = _scene.get() as BufferedBitmap?;
            _bufferReady = false;
        }
        if (bmp == null) {
            paint(dc);
            return;
        }
        if (!_bufferReady) {
            var b = bmp.getDc();
            b.setAntiAlias(true);
            paint(b);
            _bufferReady = true;
        }
        dc.drawBitmap(0, 0, bmp);
    }
}
