import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

(:background)
class FaceApp extends Application.AppBase {
    private var _view as FaceView? = null;
    private var _link as Receiver? = null;
    function initialize() { AppBase.initialize(); }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        if (Config.ALERT_URL.length() > 0) {
            Schedule.start();
        }
        _view = new FaceView();
        _link = new Receiver(_view);
        _link.start();
        return [_view];
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new AlertService()];
    }

    function onBackgroundData(data as Application.PersistableType) as Void {
        if (_link != null) { _link.find(); }
        if (data instanceof Dictionary) {
            // Віджет мовчить: далі циферблат запитує сам кожні 5 хвилин
            Application.Storage.setValue("self", true);
            System.println("self " + data["t"]);
            Application.Storage.setValue("alert", data as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
            if (_view != null) { _view.invalidate(); }
            WatchUi.requestUpdate();
        }
    }
}
