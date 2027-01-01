import Toybox.Lang;

module Config {
    // Адреса функції-посередника. Якщо порожня, мапа сіра зі знаком питання.
    (:background, :glance) const ALERT_URL as String = "";
    // Дані, старші за це, не вважаються чинними (секунди).
    (:glance) const STALE_SEC as Number = 900;
}
