import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background)
class FaceApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        if (Config.ALERT_URL.length() > 0) {
            // Garmin дозволяє фоновий запит не частіше ніж раз на 5 хвилин
            Background.registerForTemporalEvent(new Time.Duration(300));
        }
        return [new FaceView()];
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new AlertService()];
    }

    function onBackgroundData(data as Application.PersistableType) as Void {
        if (data instanceof Dictionary) {
            Application.Storage.setValue("alert", data as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
            WatchUi.requestUpdate();
        }
    }
}
