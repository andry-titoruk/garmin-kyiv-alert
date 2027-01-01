import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;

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
        var notes = ["Обід: стан лише Києва", "Мапа: стан районів і областей", "Темніша: тривога не всюди", "Старт на мапі: масштаб", "Координати цілей приблизні", "Головне джерело: сирена", "neptun.in.ua"];
        dc.setColor(0xB3B3B3, Graphics.COLOR_TRANSPARENT);
        for (var j = 0; j < notes.size(); j++) {
            dc.drawText(227, 234 + j * 27, fSmall, notes[j], 5);
        }
        hint(dc, START, 219);
    }

    // Смуга біля кнопки, як у вбудованих віджетах Garmin: кнопка щось робить на цій сторінці
    const START = 26;
    const BACK = 330;
    function hint(dc as Dc, angle as Number, radius as Number) as Void {
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(12);
        dc.drawArc(227, 227, radius, Graphics.ARC_COUNTER_CLOCKWISE, angle - 10, angle + 10);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(7);
        dc.drawArc(227, 227, radius, Graphics.ARC_COUNTER_CLOCKWISE, angle - 9, angle + 9);
    }

    // Докладна довідка: відкривається кнопкою START зі сторінки «Довідка»
    function detail(dc as Dc, n as Number, fText as FontType, fSmall as FontType) as Void {
        if (n == 0) { updates(dc, fText, fSmall); }
        if (n == 1) { source(dc, fText, fSmall); }
        if (n == 2) { limits(dc, fText, fSmall); }
        if (n == 3) { journal(dc, fText, fSmall); }
        hint(dc, BACK, 219);
    }

    // Рядки по центру: білий заголовок і сірі пояснення під ним
    function block(dc as Dc, y as Number, head as String, lines as Array<String>, font as FontType) as Void {
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, y, font, head, 5);
        dc.setColor(0xB3B3B3, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < lines.size(); i++) { dc.drawText(227, y + 26 * (i + 1), font, lines[i], 5); }
    }

    // Шкала на 20 хвилин: запити циферблата й віджета та межа, після якої дані застарілі
    function updates(dc as Dc, fText as FontType, fSmall as FontType) as Void {
        title(dc, "Оновлення", fText);
        var x0 = 87;
        var step = 14;
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, 92, fSmall, "Тривога на циферблаті: раз на 5 хв", 5);
        dc.setColor(0x6B7078, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawLine(x0, 122, x0 + 20 * step, 122);
        dc.setColor(0x5DCAA5, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i <= 20; i += 5) { dc.fillCircle(x0 + i * step, 122, 7); }
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, 154, fSmall, "Відкрита мапа віджета: раз на 30 с", 5);
        dc.setColor(0x5DCAA5, Graphics.COLOR_TRANSPARENT);
        for (var j = 0; j <= 40; j++) { dc.fillRectangle(x0 + j * step / 2 - 1, 177, 3, 14); }
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, 216, fSmall, "Якщо нових даних немає", 5);
        dc.setColor(0x5DCAA5, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x0, 238, 15 * step, 14);
        dc.setColor(0x878787, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x0 + 15 * step, 238, 5 * step, 14);
        dc.setColor(0xB3B3B3, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k <= 20; k += 5) { dc.drawText(x0 + k * step, 268, fSmall, k.toString(), 5); }
        dc.drawText(227, 294, fSmall, "хвилини", 5);
        dc.drawText(227, 324, fSmall, "Понад 15 хв: мапа сіра", 5);
        dc.drawText(227, 350, fSmall, "Час даних: рядок Оновлено", 5);
        dc.drawText(227, 376, fSmall, "Свіжий стан: відкрийте мапу", 5);
    }

    // Прихована сторінка для пошуку несправностей: час, звідки, довжина або код помилки, чи передано циферблату
    function journal(dc as Dc, fText as FontType, fSmall as FontType) as Void {
        title(dc, "Журнал", fText);
        var rows = Application.Storage.getValue("log");
        dc.setColor(0xB3B3B3, Graphics.COLOR_TRANSPARENT);
        if (!(rows instanceof Array)) {
            dc.drawText(227, 227, fSmall, "Ще порожньо", 5);
            return;
        }
        for (var i = 0; i < rows.size(); i++) {
            var r = rows[i] as Array;
            dc.drawText(227, 104 + i * 34, fSmall, AlertState.stamp(Time.now().value() - (r[0] as Number)) + ", " + r[1] + ", " + r[2] + ", " + r[3], 5);
        }
    }

    function source(dc as Dc, fText as FontType, fSmall as FontType) as Void {
        title(dc, "Звідки дані", fText);
        var names = ["neptun.in.ua", "Сервер", "Телефон", "Віджет", "Циферблат"];
        for (var i = 0; i < 5; i++) {
            var y = 90 + i * 34;
            dc.setColor(0x2A303A, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(147, y - 13, 160, 26, 8);
            dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
            dc.drawText(227, y, fSmall, names[i], 5);
            if (i < 4) {
                dc.setColor(0x5DCAA5, Graphics.COLOR_TRANSPARENT);
                dc.fillPolygon([[221, y + 14], [233, y + 14], [227, y + 20]]);
            }
        }
        block(dc, 264, "Після встановлення", ["один раз відкрийте віджет"], fSmall);
        block(dc, 326, "Телефон з інтернетом поруч", ["Цілі: до 6, не далі 250 км", "Ваше місце не передається"], fSmall);
    }

    function limits(dc as Dc, fText as FontType, fSmall as FontType) as Void {
        title(dc, "Важливо знати", fText);
        block(dc, 96, "Це не система оповіщення", ["Немає ні звуку, ні вібрації", "Орієнтуйтеся на сирену"], fSmall);
        block(dc, 190, "Тривога з’являється не одразу", ["На циферблаті зазвичай до 5 хв"], fSmall);
        block(dc, 260, "У спокої екран чорний", ["Навіть під час тривоги"], fSmall);
        block(dc, 330, "Щоб берегти заряд", ["закривайте віджет", "після перегляду"], fSmall);
    }
}
