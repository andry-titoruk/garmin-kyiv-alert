import Toybox.Background;
import Toybox.Lang;
import Toybox.Time;

// Фонові запити о :00, :05, :10 і так далі. Garmin дозволяє їх не частіше ніж раз на 5 хвилин,
// тому перший призначається на точний час, а далі повторюється через рівні проміжки.
(:background, :glance)
module Schedule {
    const STEP = 300;
    // Наскільки запит може відхилитися від рівної хвилини, перш ніж розклад вирівняється знову
    const SLACK = 59;

    function aligned(t as Number) as Boolean {
        // Годинник може спрацювати й на частку секунди раніше
        var m = t % STEP;
        return m <= SLACK || m >= STEP - SLACK;
    }

    // Запуск циферблата. Справний розклад не чіпаємо: нова реєстрація пропустила б одне оновлення.
    function start() as Void {
        var now = Time.now().value();
        var last = Background.getLastTemporalEventTime();
        var set = Background.getTemporalEventRegisteredTime();
        if (set instanceof Time.Duration && last != null && now - last.value() < 2 * STEP && aligned(last.value())) { return; }
        if (set instanceof Time.Moment && set.value() > now && set.value() - now <= 2 * STEP) { return; }
        var next = (now / STEP + 1) * STEP;
        if (last != null && next < last.value() + STEP) { next += STEP; }
        try {
            Background.registerForTemporalEvent(new Time.Moment(next));
        } catch (e) {
            // Краще невирівняні оновлення, ніж жодних
            Background.registerForTemporalEvent(new Time.Duration(STEP));
        }
    }

    // Перший запит спрацював у призначений час: далі кожні 5 хвилин від нього
    function repeat() as Void {
        if (!(Background.getTemporalEventRegisteredTime() instanceof Time.Duration)) {
            Background.registerForTemporalEvent(new Time.Duration(STEP));
        }
    }
}
