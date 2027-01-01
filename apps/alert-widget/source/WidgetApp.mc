import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

(:background, :glance)
class WidgetApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getServiceDelegate() as [System.ServiceDelegate] { return [new WidgetService()]; }
    function getInitialView() as [Views] or [Views, InputDelegates] {
        Schedule.start();
        var v = new AlertView();
        return [v, new AlertDelegate(v)];
    }
    function getGlanceView() as [GlanceView] or [GlanceView, GlanceViewDelegate] or Null { Schedule.start(); return [new AlertGlance()]; }
}

(:glance)
class Fetcher {
    var failed as Boolean = false;
    function fetch() as Void {
        if (Config.ALERT_URL.length() == 0) { failed = true; return; }
        Communications.makeWebRequest(Config.ALERT_URL, { "from" => "widget" }, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onData));
    }
    function onData(code as Number, data as Dictionary or String or Null) as Void {
        failed = !(code == 200 && data instanceof Dictionary);
        if (!failed) {
            Publisher.save(data as Dictionary, "віджет");
        } else {
            Publisher.log([Time.now().value(), "віджет", code, "ні"]);
        }
        WatchUi.requestUpdate();
    }
}

(:glance)
class AlertGlance extends WatchUi.GlanceView {
    private var _f as Fetcher = new Fetcher();
    private var _font as FontType;
    private var _src as FontType;
    function initialize() {
        GlanceView.initialize();
        _font = WatchUi.loadResource(Rez.Fonts.Text) as FontType;
        _src = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
    }
    function onShow() as Void { _f.fetch(); }
    function onUpdate(dc as Dc) as Void {
        var d = AlertState.load();
        var s = AlertState.code(d);
        var age = AlertState.age(d);
        var names = ["Немає даних", "Київ: спокійно", "Київ: спокійно", "Київ: червоний", "Київ: жовтий"];
        var colors = [0xB3B3B3, 0x5DCAA5, 0x5DCAA5, 0xFF5A58, 0xFFD60A];
        var y = dc.getHeight() / 2;
        dc.setColor(colors[s], Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, y - 30, _font, names[s], 6);
        var r = AlertState.region(d, 0);
        var oblast = ["Область: немає даних", "Область: спокійно", "Область: жовтий", "Область: червоний", "Область: жовтий", "Область: червоний"];
        dc.setColor([0xB3B3B3, 0x5DCAA5, 0xFFD60A, 0xFF5A58, 0xFFD60A, 0xFF5A58][r], Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, y, _src, oblast[r], 6);
        dc.setColor(0xB3B3B3, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, y + 28, _src, (age >= 0 ? AlertState.stamp(age) + ", " : "") + "neptun.in.ua", 6);
    }
}

class AlertView extends WatchUi.View {
    private var _f as Fetcher = new Fetcher();
    private var _page as Number = 0;
    private var _zoom as Boolean = false;
    private var _detail as Number = -1;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _mid as FontType;
    private var _text as FontType;
    private var _small as FontType;
    function initialize() {
        View.initialize();
        _mid = WatchUi.loadResource(Rez.Fonts.Mid) as FontType;
        _text = WatchUi.loadResource(Rez.Fonts.Text) as FontType;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
    }
    function onShow() as Void {
        refresh();
        _timer.start(method(:refresh), 30000, true);
    }
    function onHide() as Void { _timer.stop(); }
    // UP і DOWN або свайп: мапа, позначки, довідка; у докладній довідці її сторінки
    function turn(step as Number) as Void {
        if (_detail >= 0) {
            _detail = _detail == 3 ? 0 : (_detail + step + 3) % 3;
            WatchUi.requestUpdate();
            return;
        }
        _page = (_page + step + 3) % 3;
        refresh();
    }
    // START або дотик: на мапі масштаб, на довідці докладні сторінки
    function select() as Void {
        if (_page == 2) {
            _detail = _detail < 0 ? 0 : -1;
            WatchUi.requestUpdate();
            return;
        }
        if (_page != 0) { return; }
        _zoom = !_zoom;
        refresh();
    }
    // Утримання UP на «Довідці»: прихований журнал передач
    function journal() as Boolean {
        if (_page != 2) { return false; }
        _detail = 3;
        WatchUi.requestUpdate();
        return true;
    }
    // BACK закриває докладну довідку, а з інших сторінок виходить із віджета
    function back() as Boolean {
        if (_detail < 0) { return false; }
        _detail = -1;
        WatchUi.requestUpdate();
        return true;
    }
    function refresh() as Void {
        // На довідкових сторінках дані не потрібні
        if (_page == 0) { _f.fetch(); }
        WatchUi.requestUpdate();
    }
    function onUpdate(dc as Dc) as Void {
        dc.setAntiAlias(true);
        if (_detail >= 0) {
            HelpDraw.detail(dc, _detail, _text, _small);
            if (_detail < 3) { HelpDraw.dots(dc, _detail); }
            return;
        }
        if (_page == 1) { HelpDraw.icons(dc, _text, _small); }
        if (_page == 2) { HelpDraw.info(dc, _text, _small); }
        if (_page == 0) { map(dc); }
        HelpDraw.dots(dc, _page);
    }
    private function map(dc as Dc) as Void {
        var c = System.getClockTime();
        var d = AlertState.load();
        AlertDraw.screen(dc, c.hour.format("%02d") + ":" + c.min.format("%02d"), d, _zoom, _mid, _text, _small);
        HelpDraw.hint(dc, HelpDraw.START, 203);
    }
}

class AlertDelegate extends WatchUi.BehaviorDelegate {
    private var _v as AlertView;
    function initialize(v as AlertView) { BehaviorDelegate.initialize(); _v = v; }
    function onNextPage() as Boolean { _v.turn(1); return true; }
    function onPreviousPage() as Boolean { _v.turn(-1); return true; }
    function onSelect() as Boolean { _v.select(); return true; }
    function onMenu() as Boolean { return _v.journal(); }
    function onBack() as Boolean { return _v.back(); }
}
