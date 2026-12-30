import Toybox.Lang;
import Toybox.Math;

// Положення Сонця над Києвом. Похибка близько хвилини, інтернет не потрібен.
module Solar {
    const LAT as Float = 50.45;
    const LON as Float = 30.52;
    const RAD as Float = 0.017453293;

    function wrap(a as Float) as Float {
        while (a > 180.0) { a -= 360.0; }
        while (a < -180.0) { a += 360.0; }
        return a;
    }

    // [висота Сонця в градусах, це день, частка пройденого дня або ночі 0..1]
    function state(epoch as Number) as Array {
        var secs = epoch - 946728000;
        var n = (secs / 86400).toNumber();
        var f = (secs - n * 86400) / 86400.0;
        var d = n + f;
        var l = 280.46 + 0.9856474 * d;
        l = l - 360.0 * (l / 360.0).toNumber();
        var g = (357.528 + 0.9856003 * d) * RAD;
        var lam = (l + 1.915 * Math.sin(g) + 0.02 * Math.sin(2.0 * g)) * RAD;
        var eps = 23.437 * RAD;
        var dec = Math.asin(Math.sin(eps) * Math.sin(lam));
        var ra = Math.atan2(Math.cos(eps) * Math.sin(lam), Math.cos(lam)) / RAD;
        var h = wrap((360.0 * f + LON + wrap((l - ra).toFloat())).toFloat());
        var lat = LAT * RAD;
        var el = Math.asin(Math.sin(lat) * Math.sin(dec) + Math.cos(lat) * Math.cos(dec) * Math.cos(h * RAD)) / RAD;
        var h0 = Math.acos((Math.sin(-0.833 * RAD) - Math.sin(lat) * Math.sin(dec)) / (Math.cos(lat) * Math.cos(dec))) / RAD;
        var day = el > -0.833;
        var p = 0.0;
        if (day) {
            p = (h + h0) / (2.0 * h0);
        } else {
            var past = h > 0 ? h - h0 : h + 360.0 - h0;
            p = past / (360.0 - 2.0 * h0);
        }
        return [el.toFloat(), day, p.toFloat()];
    }

    // Вік Місяця: 0 — новий, 0.5 — повний.
    function moon(epoch as Number) as Float {
        var days = (epoch - 947182440) / 86400.0;
        var c = days / 29.530589;
        return (c - c.toNumber()).toFloat();
    }
}
