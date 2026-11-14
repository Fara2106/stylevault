import Foundation
import StyleVaultCore

/// I giorni come si leggono sullo schermo. Mezzogiorno locale: nessun fuso sposta il giorno.
/// Il calendario è sempre gregoriano, come la griglia e i giorni salvati: con il calendario islamico,
/// ebraico o persiano nel telefono, `formatted()` scriverebbe un altro numero del giorno e un altro mese.
/// Lingua e ordine delle parti restano quelli del telefono.
enum DayText {
    private static func calendar(_ locale: Locale) -> Calendar {
        var calendar = CalendarMath.local
        calendar.locale = locale
        return calendar
    }

    private static func date(_ day: String, _ calendar: Calendar) -> Date? {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))
    }

    private static func text(_ day: String, _ style: Date.FormatStyle, _ locale: Locale) -> String {
        let calendar = calendar(locale)
        guard let date = date(day, calendar) else { return day }
        var style = style
        style.locale = locale
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return date.formatted(style)
    }

    /// "ven 6"
    static func short(_ day: String, locale: Locale = .current) -> String {
        text(day, .dateTime.weekday(.abbreviated).day(), locale)
    }

    /// "venerdì 6 novembre"
    static func long(_ day: String, locale: Locale = .current) -> String {
        text(day, .dateTime.weekday(.wide).day().month(.wide), locale)
    }

    /// "6 nov 2026"
    static func medium(_ day: String, locale: Locale = .current) -> String {
        text(day, .dateTime.day().month(.abbreviated).year(), locale)
    }

    /// "novembre 2026", il titolo della griglia del calendario.
    static func month(year: Int, month: Int, locale: Locale = .current) -> String {
        text(CalendarMath.iso(year: year, month: month, day: 1), .dateTime.month(.wide).year(), locale)
    }

    /// "6 nov 2026, 10:30", per un momento preciso (l'ultimo aggiornamento del meteo).
    static func moment(_ date: Date, locale: Locale = .current) -> String {
        let calendar = calendar(locale)
        var style = Date.FormatStyle(date: .abbreviated, time: .shortened)
        style.locale = locale
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return date.formatted(style)
    }

    static func adding(_ days: Int, to day: String) -> String {
        guard let start = date(day, CalendarMath.local),
              let end = CalendarMath.local.date(byAdding: .day, value: days, to: start) else { return day }
        return CalendarMath.iso(end)
    }
}
