import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Панорама Києва для екрана 454x454.
module Scene {
    function mix(a as Number, b as Number, t as Float) as Number {
        if (t < 0.0) { t = 0.0; }
        if (t > 1.0) { t = 1.0; }
        var r = ((a >> 16) & 255) + ((((b >> 16) & 255) - ((a >> 16) & 255)) * t).toNumber();
        var g = ((a >> 8) & 255) + ((((b >> 8) & 255) - ((a >> 8) & 255)) * t).toNumber();
        var c = (a & 255) + (((b & 255) - (a & 255)) * t).toNumber();
        return (r << 16) | (g << 8) | c;
    }

    // Колір за висотою Сонця: ніч (-12), сутінки (-2), день (+10)
    function tone(el as Float, night as Number, dusk as Number, day as Number) as Number {
        if (el < -2.0) { return mix(night, dusk, (el + 12.0) / 10.0); }
        return mix(dusk, day, (el + 2.0) / 12.0);
    }

    function dome(dc as Dc, x as Number, y as Number, r as Number, wall as Number, gold as Number) as Void {
        dc.setColor(wall, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - r + 2, y, 2 * r - 4, 60);
        dc.setColor(gold, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(x, y - r / 3, r, r);
        dc.fillPolygon([[x - r / 2, y - r], [x + r / 2, y - r], [x, y - 2 * r - 4]]);
        dc.setPenWidth(2);
        dc.drawLine(x, y - 2 * r - 12, x, y - 2 * r);
        dc.drawLine(x - 3, y - 2 * r - 8, x + 4, y - 2 * r - 8);
    }

    // Будинки: x, верх, ширина
    const BACK as Array<Number> = [0, 286, 30, 34, 268, 24, 118, 282, 26, 206, 276, 22, 232, 262, 26, 300, 284, 24, 374, 270, 26, 404, 256, 24, 432, 280, 22];
    const FRONT as Array<Number> = [8, 304, 34, 46, 292, 28, 176, 298, 30, 210, 288, 30, 244, 304, 26, 352, 296, 28, 384, 284, 30, 418, 300, 36];

    function windows(dc as Dc, b as Array<Number>, lit as Boolean, off as Number) as Void {
        for (var i = 0; i < b.size(); i += 3) {
            for (var x = b[i] + 5; x < b[i] + b[i + 2] - 5; x += 8) {
                for (var y = b[i + 1] + 7; y < 336; y += 10) {
                    var k = (x * 7 + y * 13 + i * 5) % 11;
                    var on = lit && k < 8;
                    dc.setColor(on ? (k < 3 ? 0xFFE9B0 : 0xFFC34D) : off, Graphics.COLOR_TRANSPARENT);
                    dc.fillRectangle(x, y, 4, 5);
                }
            }
        }
    }

    function houses(dc as Dc, b as Array<Number>, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < b.size(); i += 3) {
            dc.fillRectangle(b[i], b[i + 1], b[i + 2], 344 - b[i + 1]);
        }
    }

    function draw(dc as Dc, sun as Array, moon as Float, goalMet as Boolean) as Void {
        var el = sun[0] as Float;
        var day = sun[1] as Boolean;
        var p = sun[2] as Float;
        var lit = goalMet && !day;

        var top = tone(el, 0x060B22, 0x1E2A5E, 0x1762B0);
        var low = tone(el, 0x16235A, 0xE07A4A, 0x5FA6E0);
        for (var i = 0; i < 28; i++) {
            var t = i / 27.0;
            dc.setColor(mix(top, low, t * t), Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, i * 12, 454, 13);
        }

        if (el < -6.0) {
            dc.setColor(0xC7D2F0, Graphics.COLOR_TRANSPARENT);
            for (var j = 0; j < 34; j++) {
                var tx = (j * 137 + 40) % 440;
                var ty = (j * 61 + 17) % 232;
                // Під датою зірок немає: вони схожі на розділові знаки
                if (ty > 56 && ty < 100 && tx > 105 && tx < 350) { continue; }
                dc.fillCircle(tx, ty, j % 5 == 0 ? 2 : 1);
            }
        }

        // Сонце або Місяць рухається вздовж ободу
        var a = Math.PI * (1.0 - p);
        var sx = (227 + 201 * Math.cos(a)).toNumber();
        var sy = (246 - 208 * Math.sin(a)).toNumber();
        if (day) {
            dc.setColor(mix(0xFF9A3C, 0xFFD84D, el / 12.0), Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(sx, sy, 15);
        } else {
            dc.setColor(0xF3EFD8, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(sx, sy, 13);
            // Тінь зсувається за фазою: молодик ліворуч, повня відкрита
            var sh = moon < 0.5 ? -52.0 * moon : 52.0 * (1.0 - moon);
            dc.setColor(mix(top, low, (sy / 324.0) * (sy / 324.0)), Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(sx + sh.toNumber(), sy, 14);
        }

        var back = tone(el, 0x1D2B5C, 0x5A4470, 0x7FA9CF);
        var front = tone(el, 0x101B40, 0x2F2B55, 0x3F6A96);
        var gold = tone(el, 0x5E5430, 0xD9963C, 0xF2C230);
        var wall = tone(el, 0x2A3A6E, 0x7A5C78, 0xE4ECF3);
        var steel = tone(el, 0x34457C, 0x6B5878, 0xC3D3E2);
        if (lit) {
            gold = 0xF2B93B;
            wall = 0x55639A;
            steel = 0x8FA0D0;
        }

        houses(dc, BACK, back);
        windows(dc, BACK, lit, mix(back, 0x000000, 0.18));

        // Телевежа
        dc.setColor(steel, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[20, 300], [32, 236], [36, 236], [48, 300]]);
        dc.fillRectangle(33, 208, 3, 30);
        dc.fillRectangle(28, 246, 13, 4);

        houses(dc, FRONT, front);
        windows(dc, FRONT, lit, mix(front, 0x000000, 0.22));

        // Схил із монастирем і дзвіницею
        dc.setColor(front, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[70, 344], [92, 318], [130, 308], [172, 320], [186, 344]]);
        dome(dc, 104, 296, 8, wall, gold);
        dome(dc, 146, 296, 8, wall, gold);
        dome(dc, 125, 284, 12, wall, gold);
        dc.setColor(wall, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(162, 276, 16, 60);
        dc.fillRectangle(165, 256, 10, 22);
        dc.setColor(gold, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(170, 254, 6, 7);
        dc.fillRectangle(169, 238, 2, 12);
        dc.setColor(lit ? 0xFFD97A : mix(wall, 0x000000, 0.25), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(168, 262, 4, 9);
        dc.fillRectangle(168, 284, 4, 9);
        dc.fillRectangle(118, 298, 4, 10);
        dc.fillRectangle(128, 298, 4, 10);

        // Монумент на пагорбі: меч і щит угорі
        dc.setColor(front, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[262, 344], [288, 316], [340, 316], [364, 344]]);
        dc.setColor(steel, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[298, 318], [304, 304], [324, 304], [330, 318]]);
        dc.fillPolygon([[306, 306], [310, 262], [318, 262], [322, 306]]);
        dc.fillCircle(314, 257, 4);
        dc.setPenWidth(4);
        dc.drawLine(311, 266, 299, 250);
        dc.drawLine(317, 266, 328, 250);
        dc.setPenWidth(2);
        dc.drawLine(299, 252, 299, 222);
        dc.drawLine(295, 246, 304, 246);
        dc.fillRectangle(323, 236, 12, 16);

        // Дніпро
        dc.setColor(tone(el, 0x070C20, 0x2A2348, 0x123F70), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, 342, 454, 112);
        dc.setColor(tone(el, 0x111A3A, 0x6B3F58, 0x2A629C), Graphics.COLOR_TRANSPARENT);
        for (var q = 0; q < 12; q++) {
            var rx = (q * 83 + 20) % 420;
            if (rx < 70 || rx > 325) { dc.fillRectangle(rx, 350 + (q * 29) % 84, 26, 2); }
        }
        if (lit) {
            dc.setColor(0x8A6A2C, Graphics.COLOR_TRANSPARENT);
            for (var w = 30; w < 430; w += 23) {
                dc.fillRectangle(w, 345, 3, 5 + (w * 7) % 9);
            }
        }
    }

    function ring(dc as Dc, part as Float) as Void {
        dc.setPenWidth(6);
        dc.setColor(0x24304F, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(227, 227, 223);
        if (part > 1.0) { part = 1.0; }
        var deg = (360 * part).toNumber();
        if (deg < 1) { return; }
        dc.setColor(0xFFC34D, Graphics.COLOR_TRANSPARENT);
        if (deg >= 360) {
            dc.drawCircle(227, 227, 223);
        } else {
            dc.drawArc(227, 227, 223, Graphics.ARC_CLOCKWISE, 90, (450 - deg) % 360);
        }
    }

    function heart(dc as Dc, x as Number, y as Number) as Void {
        dc.setColor(0xFF6B81, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - 5, y - 3, 6);
        dc.fillCircle(x + 5, y - 3, 6);
        dc.fillPolygon([[x - 11, y], [x + 11, y], [x, y + 12]]);
    }

    function step(dc as Dc, x as Number, y as Number) as Void {
        dc.setColor(0xFFC34D, Graphics.COLOR_TRANSPARENT);
        dc.fillEllipse(x - 5, y + 2, 4, 8);
        dc.fillEllipse(x + 6, y - 4, 4, 8);
        dc.fillCircle(x - 5, y + 14, 3);
        dc.fillCircle(x + 6, y + 8, 3);
    }

    function battery(dc as Dc, x as Number, y as Number, pct as Number) as Void {
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawRectangle(x, y, 28, 15);
        dc.fillRectangle(x + 28, y + 4, 3, 7);
        dc.setColor(pct <= 20 ? 0xFF6B6B : 0x5DCAA5, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x + 3, y + 3, (22 * pct / 100).toNumber(), 9);
    }

    // Час, дата й мала мапа: у буфер разом із панорамою
    function fixed(dc as Dc, time as String, date as String, alert as Number, region as Number,
                   fTime as FontType, fText as FontType, fSmall as FontType) as Void {
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, 78, fText, date, 5);
        dc.drawText(202, 148, fTime, time, 5);
        AlertDraw.badge(dc, 368, 146, alert, region, fSmall);
        if (alert != 0) {
            // Умова NEPTUN: джерело видно поруч із даними
            dc.setColor(0xD1D1D1, Graphics.COLOR_TRANSPARENT);
            dc.drawText(368, 206, fSmall, "neptun.in.ua", 5);
        }
        heart(dc, 118, 374);
        step(dc, 206, 370);
    }

    // Показники, що змінюються щосекунди
    function live(dc as Dc, hr as String, steps as String, bat as Number, fText as FontType, fSmall as FontType) as Void {
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(136, 374, fText, hr, 6);
        dc.drawText(222, 374, fText, steps, 6);
        battery(dc, 184, 404, bat);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(222, 411, fSmall, bat + "%", 6);
    }
}
