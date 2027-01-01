import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Зберігає дані віджета й передає їх циферблату
(:background, :glance)
module Publisher {
    function save(d as Dictionary, from as String) as Void {
        Application.Storage.setValue("alert", d as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
        var s = Link.encode(d);
        var result = "так";
        try {
            Complications.updateComplication(0, { :value => s });
        } catch (e) {
            result = "ні";
        }
        log([d["t"], from, s.length(), result]);
    }

    // Останні 8 передач для пошуку несправностей. Видно лише на прихованій сторінці: утримання UP на «Довідці».
    function log(row as Array) as Void {
        var old = Application.Storage.getValue("log");
        var rows = [row] as Array<Application.PropertyValueType>;
        if (old instanceof Array) {
            for (var i = 0; i < old.size() && i < 7; i++) { rows.add(old[i]); }
        }
        Application.Storage.setValue("log", rows);
    }
}

// Раз на 5 хвилин, поки віджет закритий
(:background)
class WidgetService extends System.ServiceDelegate {
    function initialize() { ServiceDelegate.initialize(); }
    function onTemporalEvent() as Void {
        Schedule.repeat();
        if (!System.getDeviceSettings().phoneConnected) { Background.exit(null); return; }
        Communications.makeWebRequest(Config.ALERT_URL, { "from" => "background" }, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onData));
    }
    function onData(code as Number, data as Dictionary or String or Null) as Void {
        if (code == 200 && data instanceof Dictionary) {
            Publisher.save(data, "фон");
        } else {
            Publisher.log([Time.now().value(), "фон", code, "ні"]);
        }
        Background.exit(null);
    }
}
