import XCTest
@testable import StyleVaultNative

/// I giorni dell'app sono gregoriani: anche con un altro calendario nel telefono il 6 novembre si legge «6».
final class DayTextTests: XCTestCase {
    private let calendars = ["it_IT", "it_IT@calendar=islamic", "it_IT@calendar=hebrew",
                             "it_IT@calendar=persian", "it_IT@calendar=buddhist", "it_IT@calendar=japanese"]

    func testIlGiornoNonCambiaConIlCalendarioDelTelefono() {
        for id in calendars {
            let locale = Locale(identifier: id)
            XCTAssertEqual(DayText.short("2026-11-06", locale: locale), "ven 6", id)
            XCTAssertEqual(DayText.long("2026-11-06", locale: locale), "venerdì 6 novembre", id)
            XCTAssertEqual(DayText.medium("2026-11-06", locale: locale), "6 nov 2026", id)
            XCTAssertEqual(DayText.month(year: 2026, month: 11, locale: locale), "novembre 2026", id)
        }
    }

    func testAncheIlMomentoDelMeteoEGregoriano() {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        let date = gregorian.date(from: DateComponents(year: 2026, month: 11, day: 6, hour: 10, minute: 30)) ?? .now
        let plain = DayText.moment(date, locale: Locale(identifier: "it_IT"))
        XCTAssertTrue(plain.contains("6 nov 2026"), plain)
        XCTAssertEqual(DayText.moment(date, locale: Locale(identifier: "it_IT@calendar=islamic")), plain)
        XCTAssertEqual(DayText.moment(date, locale: Locale(identifier: "it_IT@calendar=hebrew")), plain)
    }

    func testLaLinguaResta() {
        let locale = Locale(identifier: "en_US@calendar=islamic")
        XCTAssertEqual(DayText.short("2026-11-06", locale: locale), "Fri 6")
        XCTAssertEqual(DayText.month(year: 2026, month: 11, locale: locale), "November 2026")
    }

    func testUnGiornoNonValidoResta() {
        XCTAssertEqual(DayText.short("non-un-giorno"), "non-un-giorno")
    }
}
