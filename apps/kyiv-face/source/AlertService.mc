import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;

(:background)
class AlertService extends System.ServiceDelegate {
    function initialize() { ServiceDelegate.initialize(); }

    function onTemporalEvent() as Void {
        Communications.makeWebRequest(Config.ALERT_URL, null, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onData));
    }

    function onData(code as Number, data as Dictionary or String or Null) as Void {
        // Після помилки лишаються старі дані; за 15 хвилин вони стануть «невідомо»
        Background.exit(code == 200 && data instanceof Dictionary ? data : null);
    }
}
