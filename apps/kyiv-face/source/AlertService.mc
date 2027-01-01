import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

(:background)
class AlertService extends System.ServiceDelegate {
    // Якщо від віджета стільки часу нічого немає, циферблат робить запит сам...
    static const FALLBACK_SEC = 590;
    // ...і далі повторює щоразу, доки віджет не відгукнеться
    static const SELF_SEC = 240;

    function initialize() { ServiceDelegate.initialize(); }

    function onTemporalEvent() as Void {
        Schedule.repeat();
        // Без телефона запит приречений: не будимо радіо даремно
        var d = Application.Storage.getValue("alert");
        var limit = Application.Storage.getValue("self") == true ? SELF_SEC : FALLBACK_SEC;
        if (d instanceof Dictionary && d["t"] instanceof Number && Time.now().value() - (d["t"] as Number) < limit) {
            Background.exit(null);
            return;
        }
        if (!System.getDeviceSettings().phoneConnected) { Background.exit(null); return; }
        Communications.makeWebRequest(Config.ALERT_URL, { "from" => "face" }, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onData));
    }

    function onData(code as Number, data as Dictionary or String or Null) as Void {
        // Після помилки лишаються старі дані; за 15 хвилин вони стануть «невідомо»
        Background.exit(code == 200 && data instanceof Dictionary ? data : null);
    }
}
