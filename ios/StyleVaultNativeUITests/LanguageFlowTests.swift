import XCTest

/// Un telefono in una lingua che l'app non ha: schede e date devono parlare la stessa lingua.
final class LanguageFlowTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testTelefonoInTedescoVedeTuttoInInglese() {
        check(languages: "(de)", locale: "de_DE", tab: "Calendar", language: "en")
    }

    func testTelefonoInTedescoConLItalianoVedeTuttoInItaliano() {
        check(languages: "(de, it)", locale: "de_DE", tab: "Calendario", language: "it")
    }

    private func check(languages: String, locale: String, tab label: String, language: String) {
        let app = XCUIApplication()
        app.launchArguments = ["-SVMemoryStore", "-SVFakeForecast", "-SVFakePosition", "-SVSeedWardrobe",
                               "-AppleLanguages", languages, "-AppleLocale", locale]
        app.launch()
        let calendarTab = tab(app, label)
        XCTAssertTrue(calendarTab.waitForExistence(timeout: 20), "schede non in \(language)")
        calendarTab.tap()
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.locale = Locale(identifier: language)
        let month = gregorian.standaloneMonthSymbols[gregorian.component(.month, from: Date()) - 1]
        let title = app.descendants(matching: .any)["calendar-month"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertTrue(title.label.localizedCaseInsensitiveContains(month), "mese «\(title.label)», atteso «\(month)»")
    }
}
