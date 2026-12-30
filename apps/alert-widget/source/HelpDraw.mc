import Toybox.Graphics;
import Toybox.Lang;

// Довідкові сторінки віджета. У шрифтах немає дужок і більшості великих латинських літер.
module HelpDraw {
    function dots(dc as Dc, page as Number) as Void {
        for (var i = 0; i < 3; i++) {
            dc.setColor(i == page ? 0xFFFFFF : 0x6B7078, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(24, 209 + i * 18, i == page ? 5 : 4);
        }
    }

    function title(dc as Dc, text as String, font as FontType) as Void {
        dc.setColor(0x101318, 0x101318);
        dc.clear();
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, 50, font, text, 5);
    }

    function icons(dc as Dc, fText as FontType, fSmall as FontType) as Void {
        title(dc, "Позначки", fText);
        var names = ["БпЛА, шахед, FPV", "Ракета", "Балістика", "КАБ, керована бомба", "МіГ-31К", "Розвідник, невідома ціль", "У колі: курс невідомий", "Тьмяна: лише напрямок"];
        var codes = [0, 1, 2, 3, 4, 5, 0, 0];
        for (var i = 0; i < names.size(); i++) {
            var y = 94 + i * 39;
            AlertDraw.target(dc, 98.0, y.toFloat(), codes[i], i == 6 ? -1 : 90, i == 7);
            dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
            dc.drawText(136, y, fSmall, names[i], 6);
        }
        dc.setColor(0xB3B3B3, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, 404, fSmall, "Риска: куди летить", 5);
    }

    function info(dc as Dc, fText as FontType, fSmall as FontType) as Void {
        title(dc, "Довідка", fText);
        var names = ["Тривоги немає", "Жовтий рівень", "Червоний рівень", "Даним понад 15 хв"];
        var colors = [0x5DCAA5, 0xFFD60A, 0xFF5A58, 0x878787];
        for (var i = 0; i < names.size(); i++) {
            var y = 96 + i * 34;
            dc.setColor(colors[i], Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(112, y, 10);
            dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
            dc.drawText(136, y, fSmall, names[i], 6);
        }
        var notes = ["Обід: стан лише Києва", "Мапа: стан районів і областей", "Темніша: тривога не всюди", "Старт: масштаб мапи", "Координати цілей приблизні", "Головне джерело: сирена", "neptun.in.ua"];
        dc.setColor(0xB3B3B3, Graphics.COLOR_TRANSPARENT);
        for (var j = 0; j < notes.size(); j++) {
            dc.drawText(227, 242 + j * 27, fSmall, notes[j], 5);
        }
    }
}
