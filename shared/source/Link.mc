import Toybox.Lang;

// Один рядок для передачі даних із віджета на циферблат (Garmin Complications).
// Спершу час і стани, потім цілі, наприкінці "e": якщо рядок обрізано, цілі відкидаються, а стани лишаються.
(:background, :glance)
module Link {
    const LABEL = "kyiv-alert-link";

    function num(d as Dictionary, key as String) as Number {
        return d[key] instanceof Number ? d[key] as Number : 0;
    }

    function digits(a as Object?, size as Number) as String {
        var s = "";
        for (var i = 0; i < size; i++) {
            s += a instanceof Array && i < a.size() ? a[i].toString() : "0";
        }
        return s;
    }

    function encode(d as Dictionary) as String {
        var s = num(d, "t") + "," + num(d, "k") + "," + num(d, "kl") + "," + num(d, "ks") + "," + num(d, "o") + "," + num(d, "os")
            + "," + digits(d["n"], 5) + "," + digits(d["r"], 7) + ",";
        var th = d["th"];
        if (th instanceof Array) {
            for (var i = 0; i < th.size(); i++) {
                var a = th[i] as Array;
                for (var j = 0; j < a.size(); j++) { s += a[j].toString() + (j < a.size() - 1 ? ":" : ","); }
            }
            return s + "e";
        }
        // Дані про цілі недоступні
        return s + "x";
    }

    function split(s as String, sep as String) as Array<String> {
        var out = [] as Array<String>;
        var p = s.find(sep);
        while (p != null) {
            out.add(s.substring(0, p) as String);
            s = s.substring(p + 1, s.length()) as String;
            p = s.find(sep);
        }
        out.add(s);
        return out;
    }

    function list(s as String, size as Number) as Array<Number>? {
        if (s.length() != size) { return null; }
        var out = [] as Array<Number>;
        for (var i = 0; i < size; i++) {
            var v = (s.substring(i, i + 1) as String).toNumber();
            if (v == null) { return null; }
            out.add(v);
        }
        return out;
    }

    // null, якщо стани пошкоджено: тоді циферблат лишає попередні дані
    function decode(s as String) as Dictionary? {
        var p = split(s, ",");
        if (p.size() < 9) { return null; }
        var keys = ["t", "k", "kl", "ks", "o", "os"];
        var d = {} as Dictionary;
        for (var i = 0; i < 6; i++) {
            var v = p[i].toNumber();
            if (v == null) { return null; }
            d[keys[i]] = v;
        }
        var n = list(p[6], 5);
        var r = list(p[7], 7);
        if (n == null || r == null) { return null; }
        d["n"] = n;
        d["r"] = r;
        if (!p[p.size() - 1].equals("e")) { return d; }
        var th = [] as Array<Array<Number> >;
        for (var j = 8; j < p.size() - 1; j++) {
            var f = split(p[j], ":");
            if (f.size() != 6) { return d; }
            var a = [] as Array<Number>;
            for (var q = 0; q < 6; q++) {
                var w = f[q].toNumber();
                if (w == null) { return d; }
                a.add(w);
            }
            th.add(a);
        }
        d["th"] = th;
        return d;
    }
}
