import Toybox.Application;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;

(:glance)
module AlertState {
    function load() as Dictionary? {
        var d = Application.Storage.getValue("alert");
        return d instanceof Dictionary ? d as Dictionary : null;
    }

    function age(d as Dictionary?) as Number {
        if (d == null || !(d["t"] instanceof Number)) { return -1; }
        var a = Time.now().value() - (d["t"] as Number);
        return a < 0 ? 0 : a;
    }

    // Коли дані отримано: година й хвилина, а якщо минуло понад 12 годин, то дата
    function stamp(age as Number) as String {
        var g = Gregorian.info(new Time.Moment(Time.now().value() - age), Time.FORMAT_SHORT);
        if (age >= 43200) { return (g.day as Number).format("%02d") + "." + (g.month as Number).format("%02d"); }
        var h = g.hour as Number;
        if (!System.getDeviceSettings().is24Hour) { h = h % 12 == 0 ? 12 : h % 12; }
        return h.format("%02d") + ":" + (g.min as Number).format("%02d");
    }

    // 0 невідомо, 1 спокійно, 2 тривога в області, 3 тривога в Києві (червоний рівень або не вказаний),
    // 4 тривога в Києві, жовтий рівень
    function code(d as Dictionary?) as Number {
        var a = age(d);
        if (d == null || a < 0 || a > Config.STALE_SEC) { return 0; }
        if (!(d["k"] instanceof Number) || !(d["o"] instanceof Number)) { return 0; }
        if ((d["k"] as Number) == 1) {
            return d["kl"] instanceof Number && (d["kl"] as Number) == 1 ? 4 : 3;
        }
        return (d["o"] as Number) > 0 ? 2 : 1;
    }

    // Стан області: 0 невідомо, 1 спокійно, 2 і 3 жовтий і червоний у частині районів, 4 і 5 у всій області.
    // i: 0 Київська, далі сусідні в порядку Outlines.AREAS
    function region(d as Dictionary?, i as Number) as Number {
        if (d == null || code(d) == 0) { return 0; }
        var v = d["os"];
        if (i > 0) {
            var n = d["n"];
            v = n instanceof Array && n.size() >= i ? n[i - 1] : null;
        }
        return v instanceof Number && v >= 0 && v <= 5 ? v : 0;
    }

    // Стан району в порядку Outlines.RAIONS; без даних про райони береться стан області
    function raion(d as Dictionary?, i as Number) as Number {
        if (d == null || code(d) == 0) { return 0; }
        var r = d["r"];
        if (!(r instanceof Array) || r.size() <= i) { return region(d, 0); }
        var v = r[i];
        return v instanceof Number && v >= 0 && v <= 5 ? v : 0;
    }

    // Перший рядок: лише Київ
    function kyivText(d as Dictionary?) as String {
        var s = code(d);
        if (s == 0) { return "Дані застаріли"; }
        if (s == 4) { return "Київ: жовтий рівень"; }
        if (s == 3) { return d != null && d["kl"] instanceof Number && (d["kl"] as Number) == 2 ? "Київ: червоний рівень" : "Тривога в Києві"; }
        return "Київ: тривоги немає";
    }

    // Другий рядок: лише область, без Києва
    function oblastText(d as Dictionary?) as String {
        var o = region(d, 0);
        if (o == 0) { return ""; }
        if (o == 1) { return "Область: тривоги немає"; }
        var yellow = 0;
        var red = 0;
        for (var i = 0; i < 7; i++) {
            var v = raion(d, i);
            if (v == 2 || v == 4) { yellow++; }
            if (v == 3 || v == 5) { red++; }
        }
        if (yellow > 0 && red > 0) { return "Райони: червоний " + red + ", жовтий " + yellow; }
        var level = red > 0 ? "Область: червоний" : "Область: жовтий";
        return red + yellow == 7 ? level + " рівень" : level + ", " + (red + yellow) + " з 7 районів";
    }

    function threats(d as Dictionary?) as Array? {
        return d != null && d["th"] instanceof Array ? d["th"] as Array : null;
    }
}
