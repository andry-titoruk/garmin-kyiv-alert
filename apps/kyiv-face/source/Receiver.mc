import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Отримує дані від віджета «Тривога Київ»
class Receiver {
    private var _view as FaceView;
    private var _id as Complications.Id? = null;

    function initialize(view as FaceView) { _view = view; }

    function start() as Void {
        Complications.registerComplicationChangeCallback(method(:onChanged));
        find();
    }

    // Віджет могли встановити пізніше за циферблат, тому пошук повторюється
    function find() as Void {
        if (_id != null) { return; }
        var it = Complications.getComplications();
        var c = it.next();
        while (c != null) {
            if (c.getType() == Complications.COMPLICATION_TYPE_INVALID && Link.LABEL.equals(c.longLabel)) {
                _id = c.complicationId;
                Complications.subscribeToUpdates(_id);
                accept(c.value);
                return;
            }
            c = it.next();
        }
    }

    function onChanged(id as Complications.Id) as Void {
        if (_id == null || !id.equals(_id)) { return; }
        try {
            accept(Complications.getComplication(id).value);
        } catch (e) {
            _id = null;
        }
    }

    private function accept(v as Object?) as Void {
        if (!(v instanceof String)) { return; }
        var d = Link.decode(v);
        if (d == null) { return; }
        var old = AlertState.load();
        var fresh = Time.now().value() - (d["t"] as Number) < AlertService.FALLBACK_SEC;
        // Поки дані віджета свіжі, діють саме вони; інакше новіші з двох
        if (!fresh && old != null && old["t"] instanceof Number && (old["t"] as Number) > (d["t"] as Number)) { return; }
        Application.Storage.setValue("alert", d as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
        Application.Storage.setValue("self", false);
        System.println("link " + d["t"] + " " + v.length());
        _view.invalidate();
        WatchUi.requestUpdate();
    }
}
