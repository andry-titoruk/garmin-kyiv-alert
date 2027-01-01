import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Контур Київської області в кілометрах від центру Києва (схід, південь).
module AlertDraw {
    const OBLAST as Array<Number> = [-55, -120, -52, -110, -24, -118, -12, -108, -14, -101, 3, -89, -1, -64, 6, -64, 18, -47, 16, -36, 43, -36, 50, -26, 46, -16, 57, -6, 79, -8, 95, -20, 109, -10, 103, -2, 116, 9, 113, 25, 100, 32, 98, 44, 104, 44, 98, 56, 92, 54, 85, 67, 75, 60, 69, 67, 65, 52, 55, 51, 61, 60, 49, 67, 45, 100, 28, 121, -3, 121, -10, 135, -35, 124, -45, 141, -54, 141, -72, 120, -66, 105, -77, 72, -56, 57, -59, 14, -68, 3, -76, 4, -71, -2, -76, -19, -65, -31, -74, -36, -69, -41, -79, -56, -72, -68, -85, -75, -89, -91, -80, -97, -81, -106, -72, -105, -70, -115];

    function outline(cx as Numeric, cy as Numeric, s as Float) as Array {
        var pts = [];
        for (var i = 0; i < OBLAST.size(); i += 2) {
            pts.add([(cx + OBLAST[i] * s).toNumber(), (cy + OBLAST[i + 1] * s).toNumber()]);
        }
        return pts;
    }

    function strokePoly(dc as Dc, pts as Array) as Void {
        var n = pts.size();
        for (var i = 0; i < n; i++) {
            var a = pts[i];
            var b = pts[(i + 1) % n];
            dc.drawLine(a[0], a[1], b[0], b[1]);
        }
    }

    // Колір області на мапі за станом із AlertState.region
    function areaColor(status as Number) as Number {
        return [0x23282F, 0x08473A, 0x5A4C00, 0x6B1F1F, 0x8F7900, 0xA82A2A][status];
    }

    // Мапа-індикатор області. Крапка: Київ. state з AlertState.code, region з AlertState.region
    function badge(dc as Dc, cx as Number, cy as Number, state as Number, region as Number, font as FontType) as Void {
        var color = 0x4A5568;
        if (state == 1) { color = 0x1D9E75; }
        if (state >= 2) { color = 0xD98A14; }
        if (state >= 2 && (region == 2 || region == 4)) { color = 0xE0B400; }
        if (state >= 2 && (region == 3 || region == 5)) { color = 0xE24B4A; }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var pts = outline(cx, cy, 0.25);
        dc.fillPolygon(pts);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        strokePoly(dc, pts);
        if (state == 0) {
            dc.drawText(cx + 3, cy + 2, font, "?", 5);
            return;
        }
        // Зелена крапка: у самому Києві тривоги немає
        dc.fillCircle(cx, cy, 7);
        dc.setColor(state <= 2 ? 0x0F8A5F : 0xE24B4A, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, 5);
    }

    function typeName(code as Number) as String {
        var names = ["БпЛА", "Ракета", "Балістика", "КАБ", "МіГ-31К", "Розвідник", "FPV", "Шахед", "Ціль"];
        return code >= 0 && code < names.size() ? names[code] : "Ціль";
    }

    function fillKm(dc as Dc, km as Array, cx as Number, cy as Number, s as Float, color as Number) as Void {
        var pts = [];
        for (var i = 0; i < km.size(); i += 2) {
            pts.add([(cx + (km[i] as Numeric) * s).toNumber(), (cy + (km[i + 1] as Numeric) * s).toNumber()]);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
    }

    // Ламана в кілометрах; closed з'єднує кінець із початком
    function strokeKm(dc as Dc, km as Array, cx as Number, cy as Number, s as Float, closed as Boolean) as Void {
        var n = km.size();
        var px = cx + (km[closed ? n - 2 : 0] as Numeric) * s;
        var py = cy + (km[closed ? n - 1 : 1] as Numeric) * s;
        for (var i = closed ? 0 : 2; i < n; i += 2) {
            var x = cx + (km[i] as Numeric) * s;
            var y = cy + (km[i + 1] as Numeric) * s;
            dc.drawLine(px, py, x, y);
            px = x;
            py = y;
        }
    }

    // Силуети цілей носом угору, у пікселях
    const DRONE as Array<Number> = [0, -13, 13, 9, 4, 7, 0, 12, -4, 7, -13, 9];
    const MISSILE as Array<Number> = [0, -15, 3, -10, 3, -2, 11, 4, 11, 7, 3, 5, 3, 9, 6, 14, -6, 14, -3, 9, -3, 5, -11, 7, -11, 4, -3, -2, -3, -10];
    const BALLISTIC as Array<Number> = [0, -15, 5, -6, 5, 6, 10, 14, -10, 14, -5, 6, -5, -6];
    const BOMB as Array<Number> = [0, -11, 5, -6, 5, -2, 14, -2, 14, 3, 5, 3, 3, 9, 6, 13, -6, 13, -3, 9, -5, 3, -14, 3, -14, -2, -5, -2, -5, -6];
    const OTHER as Array<Number> = [0, -10, 9, 0, 0, 10, -9, 0];

    // Курс відомий: силует повернутий, попереду риска. Невідомий: силует у колі, без напрямку.
    // Колір за ступенем небезпеки, який NEPTUN дає типові цілі. Окремого рівня для цілі в даних немає.
    function targetColor(code as Number) as Number {
        if (code == 1 || code == 2 || code == 4) { return 0xFF6B66; }
        if (code == 5 || code == 8) { return 0xA9C7E8; }
        return 0xFFD60A;
    }

    // dim: показано лише напрямок
    function target(dc as Dc, x as Float, y as Float, code as Number, hdg as Number, dim as Boolean) as Void {
        var color = targetColor(code);
        if (dim) { color = (color >> 1) & 0x7F7F7F; }
        var shape = OTHER;
        if (code == 0 || code == 6 || code == 7) { shape = DRONE; }
        if (code == 1) { shape = MISSILE; }
        if (code == 2) { shape = BALLISTIC; }
        if (code == 3) { shape = BOMB; }
        var a = (hdg < 0 ? 0 : hdg) * 0.017453293;
        var sn = Math.sin(a);
        var cs = Math.cos(a);
        var pts = [];
        for (var i = 0; i < shape.size(); i += 2) {
            pts.add([(x + shape[i] * cs - shape[i + 1] * sn).toNumber(), (y + shape[i] * sn + shape[i + 1] * cs).toNumber()]);
        }
        // Чорний обідок відділяє силует від заливки того самого кольору
        for (var pass = 0; pass < 2; pass++) {
            dc.setColor(pass == 0 ? 0x000000 : color, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(pass == 0 ? 6 : 2);
            if (pass == 0) { strokePoly(dc, pts); }
            dc.fillPolygon(pts);
            if (hdg < 0) {
                dc.drawCircle(x, y, 19);
            } else {
                dc.drawLine(x + sn * 18, y - cs * 18, x + sn * 26, y - cs * 26);
            }
        }
    }

    // Масштаб рискою, як на друкованих мапах
    function scaleBar(dc as Dc, x as Number, y as Number, km as Number, s as Float, font as FontType, halo as Number) as Void {
        var w = (km * s).toNumber();
        dc.setColor(0xD1D1D1, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(x, y, x + w, y);
        dc.drawLine(x, y - 6, x, y + 1);
        dc.drawLine(x + w, y - 6, x + w, y + 1);
        label(dc, x + w / 2, y - 19, font, km + " км", 0xD1D1D1, halo);
    }

    // Напис поверх мапи з темним обідком, щоб читався на будь-якому тлі
    function label(dc as Dc, x as Number, y as Number, font as FontType, text as String, color as Number, halo as Number) as Void {
        dc.setColor(halo, Graphics.COLOR_TRANSPARENT);
        for (var i = -2; i <= 2; i += 2) {
            for (var j = -2; j <= 2; j += 2) {
                if (i != 0 || j != 0) { dc.drawText(x + i, y + j, font, text, 5); }
            }
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, 5);
    }

    // Чи можна намалювати ціль тут: усередині обода й не під написами
    function free(x as Float, y as Float) as Boolean {
        var dx = x - 227;
        var dy = y - 227;
        // Праворуч угорі місце для смуги біля START (HelpDraw.hint)
        var max = dx > 120 && dy < -25 && dy > -150 ? 166 : 190;
        if (dx * dx + dy * dy > max * max) { return false; }
        if (y > 276 && dx.abs() < 165) { return false; }
        return !(y < 100 && dx.abs() < 95);
    }

    // Повний екран. d: дані з AlertState.load. zoom: наближений Київ.
    // Обід і перший рядок показують лише стан Києва, другий рядок і заливка районів показують область.
    function screen(dc as Dc, time as String, d as Dictionary?, zoom as Boolean,
                    fMid as FontType, fText as FontType, fSmall as FontType) as Void {
        var state = AlertState.code(d);
        var age = AlertState.age(d);
        var th = AlertState.threats(d);
        var bgs = [0x101318, 0x04150F, 0x04150F, 0x170606, 0x141200];
        var lines = [0x878787, 0x5DCAA5, 0x5DCAA5, 0xFF5A58, 0xFFD60A];
        dc.setColor(bgs[state], bgs[state]);
        dc.clear();

        var s = zoom ? 2.0 : 0.72;
        var cx = 220;
        var cy = 194;
        for (var r = 0; r < Outlines.AREAS.size(); r++) {
            var parts = Outlines.AREAS[r];
            for (var q = 0; q < parts.size(); q++) {
                fillKm(dc, parts[q], cx, cy, s, areaColor(AlertState.region(d, r + 1)));
            }
        }
        for (var u = 0; u < Outlines.RAIONS.size(); u++) {
            var bits = Outlines.RAIONS[u];
            for (var w = 0; w < bits.size(); w++) {
                fillKm(dc, bits[w], cx, cy, s, areaColor(AlertState.raion(d, u)));
            }
        }
        // Київ має власний стан, незалежний від області
        fillKm(dc, Outlines.KYIV, cx, cy, s, areaColor([0, 1, 1, 5, 4][state]));
        dc.setColor(0x7C828A, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        for (var n = 0; n < Outlines.BORDERS.size(); n++) {
            strokeKm(dc, Outlines.BORDERS[n], cx, cy, s, false);
        }
        for (var e = 0; e < Outlines.RAION_BORDERS.size(); e++) {
            strokeKm(dc, Outlines.RAION_BORDERS[e], cx, cy, s, false);
        }
        dc.setColor(0xDADDE1, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        for (var m = 0; m < Outlines.OBLAST.size(); m++) {
            strokeKm(dc, Outlines.OBLAST[m], cx, cy, s, false);
        }
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(zoom ? 2 : 1);
        strokeKm(dc, Outlines.KYIV, cx, cy, s, true);
        dc.fillCircle(cx, cy, zoom ? 4 : 2);

        var line = "";
        if (state >= 2 && th == null) {
            line = "Цілі: немає даних";
        } else if (state >= 2 && th != null) {
            // Найближчі цілі малюються останніми, щоб бути зверху
            for (var j = th.size() - 1; j >= 0; j--) {
                var t = th[j] as Array<Number>;
                if (t[5] < 0) { continue; }
                var dx = t[2] * s;
                var dy = t[3] * s;
                // Ціль за краєм або під написом присувається до центру: напрямок правильний, місце ні, тому вона тьмяна
                var f = 1.0;
                while (f > 0.05 && !free(cx + dx * f, cy + dy * f)) { f -= 0.02; }
                target(dc, cx + dx * f, cy + dy * f, t[0], t[4], f < 1.0);
            }
            if (th.size() > 0) {
                var a = th[0] as Array<Number>;
                line = typeName(a[0]) + (a[1] > 1 ? " ×" + a[1] : "") + (a[5] >= 0 ? ", " + a[5] + " км" : ", район невідомий");
            }
        }
        scaleBar(dc, 62, 290, zoom ? 20 : 50, s, fSmall, bgs[state]);

        dc.setColor(lines[state], Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(8);
        for (var i = 0; i < 24; i++) {
            dc.drawArc(227, 227, 219, Graphics.ARC_COUNTER_CLOCKWISE, i * 15 + 2, i * 15 + 13);
        }
        label(dc, 227, 58, fMid, time, 0xFFFFFF, bgs[state]);

        label(dc, 227, 306, fText, AlertState.kyivText(d), 0xFFFFFF, bgs[state]);
        label(dc, 227, 333, fSmall, AlertState.oblastText(d), 0xFFFFFF, bgs[state]);
        label(dc, 227, 357, fSmall, line, 0xFFFFFF, bgs[state]);
        label(dc, 227, 381, fSmall, age >= 0 ? "Оновлено " + AlertState.stamp(age) : "Ще не оновлено", 0xE0E0E0, bgs[state]);
        label(dc, 227, 405, fSmall, "neptun.in.ua", 0xE0E0E0, bgs[state]);
    }
}
