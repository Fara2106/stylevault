import OSLog
import StyleVaultCore
import SwiftData
import SwiftUI

/// La sezione Wishlist. Un desiderio si apre nel negozio, si compra o si cancella.
struct WishlistSection: View {
    @State private var removing: WishlistItem?
    let onAdd: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(CutoutWorker.self) private var cutoutWorker
    @Query(sort: \WishlistItem.createdAt) private var wishes: [WishlistItem]

    @State private var saveFailed = false
    private let logger = Logger(subsystem: "it.faraoni.stylevault.nativa", category: "wardrobe")

    var body: some View {
        content.saveFailedAlert($saveFailed)
    }

    @ViewBuilder private var content: some View {
        if wishes.isEmpty {
            VStack(spacing: 12) {
                Text("wishlist.emptyState").font(.headline).foregroundStyle(Palette.ink)
                Button("wishlist.emptyAction", action: onAdd)
                    .buttonStyle(InkButtonStyle())
                    .accessibilityIdentifier("wishlist-empty-add")
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else {
            LazyVGrid(columns: GridItem.cardColumns, spacing: 16) {
                ForEach(wishes) { wish in
                    card(for: wish)
                }
            }
        }
    }

    private func card(for wish: WishlistItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ItemCard(name: wish.name, brand: wish.brand, colors: wish.colors, photo: wish.photoFront)
            HStack(spacing: 4) {
                if let url = wish.sourceURL.flatMap(LinkText.httpURL(from:)) {
                    Link(destination: url) {
                        Image(systemName: "arrow.up.right.square").frame(width: 44, height: 44)
                    }
                    .tint(Palette.link)
                    .accessibilityLabel(Text("wishlist.openLink"))
                }
                Button("wishlist.bought") { buy(wish) }
                    .buttonStyle(.bordered)
                    .tint(Palette.ink)
                    .font(.footnote)
                    .accessibilityHint(Text("wishlist.moveToWardrobe"))
                    .accessibilityIdentifier("wish-bought")
                Spacer(minLength: 0)
                Button { removing = wish } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(Palette.muted)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("common.delete"))
                .accessibilityIdentifier("wish-delete")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("wish-card")
        .alert("native.wishlist.removeTitle", isPresented: Binding(get: { removing?.id == wish.id }, set: { if !$0 { removing = nil } })) {
            Button("common.cancel", role: .cancel) { removing = nil }
            Button("common.delete", role: .destructive) {
                remove(wish)
                removing = nil
            }
        }
    }

    private func buy(_ wish: WishlistItem) {
        saveFailed = !Saving.attempt(context, logger, "Spostamento nel guardaroba non riuscito") {
            let item = try WardrobeStore.moveToWardrobe(wish, in: context)
            if item.photoFront != nil { cutoutWorker.enqueue(item.id) }
        }
    }

    private func remove(_ wish: WishlistItem) {
        saveFailed = !Saving.attempt(context, logger, "Cancellazione del desiderio non riuscita") {
            try WardrobeStore.delete(wish, in: context)
        }
    }
}
