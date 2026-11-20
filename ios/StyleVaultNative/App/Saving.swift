import OSLog
import SwiftData
import SwiftUI

/// Un salvataggio che non riesce (per esempio con il telefono pieno) non passa in silenzio: le modifiche a metà
/// si annullano, così ciò che si vede è ciò che è salvato, e la schermata mostra l'avviso.
@MainActor enum Saving {
    private struct Simulated: Error {}

    /// Solo nei test: con `-SVFailSaves` ogni salvataggio dell'interfaccia fallisce.
    private static var failsForTesting: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-SVFailSaves")
        #else
        false
        #endif
    }

    /// `true` se è andato tutto bene.
    @discardableResult
    static func attempt(_ context: ModelContext, _ logger: Logger, _ what: String, _ action: () throws -> Void) -> Bool {
        do {
            if failsForTesting { throw Simulated() }
            try action()
            return true
        } catch {
            context.rollback()
            logger.error("\(what, privacy: .public): \(error)")
            return false
        }
    }
}

extension View {
    /// L'avviso comune per un salvataggio non riuscito.
    func saveFailedAlert(_ isPresented: Binding<Bool>) -> some View {
        alert("native.saveFailed.title", isPresented: isPresented) {
            Button("common.close", role: .cancel) {}
        } message: {
            Text("native.saveFailed.message")
        }
    }
}
