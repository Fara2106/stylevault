import OSLog
import StyleVaultCore
import SwiftData
import SwiftUI

enum WardrobeSection: Hashable { case wardrobe, wishlist }

/// A guardaroba vuoto: come si aggiunge un capo e a cosa serve.
struct EmptyWardrobeHint: View {
    var body: some View {
        Text("native.wardrobe.emptyHint")
            .font(.footnote)
            .foregroundStyle(Palette.muted)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 320)
            .accessibilityIdentifier("wardrobe-empty-hint")
    }
}

/// La schermata Guardaroba.
struct WardrobeView: View {
    let onAdd: (AddDestination) -> Void

    @Environment(\.modelContext) private var context
    @Query(sort: \Item.createdAt) private var items: [Item]
    @Query(sort: \WishlistItem.createdAt) private var wishes: [WishlistItem]
    @Query private var customCategories: [CustomCategory]

    @State private var section = WardrobeSection.wardrobe
    @State private var filter = WardrobeFilter()
    @State private var isCategoryInUse = false
    @FocusState private var isSearching: Bool
    /// Il capo aperto. Si apre dopo aver chiuso la tastiera della ricerca: se resta aperta durante il passaggio,
    /// al ritorno il sistema la riapre e copre le tab (iOS 18 e 27).
    @State private var openItem: UUID?

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var saveFailed = false
    private let logger = Logger(subsystem: "it.faraoni.stylevault.nativa", category: "wardrobe")

    private var filtered: [Item] {
        items.filter { filter.matches(name: $0.name, brand: $0.brand, category: $0.category, favorite: $0.favorite) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if section == .wardrobe {
                        wardrobeContent
                    } else {
                        WishlistSection { onAdd(.wishlist) }
                    }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationDestination(item: $openItem) { ItemDetailView(itemID: $0) }
            .background(Palette.bg)
            // Su iPad le tab stanno nella fascia della barra: nasconderla fa salire la pagina sotto di loro
            // quando si torna dal dettaglio.
            .toolbar(sizeClass == .regular ? .automatic : .hidden, for: .navigationBar)
            .saveFailedAlert($saveFailed)
            .alert("native.category.inUse", isPresented: $isCategoryInUse) {
                Button("common.close", role: .cancel) {}
            }
        }
        // L'accento sui tasti dei messaggi non arriva a 4,5:1.
        .tint(Palette.ink)
    }

    private func deleteCategory(_ choice: CategoryChoice) {
        guard let category = customCategories.first(where: { $0.id == choice.id }) else { return }
        saveFailed = !Saving.attempt(context, logger, "Cancellazione della categoria non riuscita") {
            if try CustomCategoryStore.delete(category, in: context) {
                if filter.category == choice.id { filter.category = nil }
            } else {
                isCategoryInUse = true
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedStringKey(section == .wardrobe ? "wardrobe.title" : "wishlist.title"))
                .displayFont(30)
                .foregroundStyle(Palette.ink)
            Group {
                if section == .wardrobe {
                    Text("native.wardrobe.count \(items.count)")
                } else {
                    Text("wishlist.subtitle")
                }
            }
            .font(.footnote)
            .foregroundStyle(Palette.muted)
            AdaptiveRow(spacing: 8, alignment: .leading) {
                Chip(text: Text("wardrobe.tabWardrobe"), isSelected: section == .wardrobe) { section = .wardrobe }
                    .accessibilityIdentifier("wardrobe-section-wardrobe")
                Chip(text: wishlistTitle, isSelected: section == .wishlist) { section = .wishlist }
                    .accessibilityIdentifier("wardrobe-section-wishlist")
            }
        }
    }

    private var wishlistTitle: Text {
        wishes.isEmpty ? Text("wardrobe.tabWishlist") : Text("wardrobe.tabWishlist") + Text(verbatim: " \(wishes.count)")
    }

    @ViewBuilder private var wardrobeContent: some View {
        toolbarRow
        CategoryChips(selection: $filter.category, choices: CategoryChoice.all(custom: customCategories),
                      onDelete: deleteCategory)
        if filtered.isEmpty {
            emptyState
        } else {
            LazyVGrid(columns: GridItem.cardColumns, spacing: 16) {
                ForEach(filtered) { item in
                    card(for: item)
                }
            }
        }
    }

    private var toolbarRow: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Palette.muted)
                TextField("wardrobe.searchPlaceholder", text: $filter.search,
                          prompt: Text("wardrobe.searchPlaceholder").foregroundStyle(Palette.muted))
                    .autocorrectionDisabled()
                    .focused($isSearching)
                    .accessibilityIdentifier("wardrobe-search")
            }
            .padding(10)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Palette.border))
            .contentShape(RoundedRectangle(cornerRadius: 10))
            .onTapGesture { isSearching = true }
            FavoriteButton(isFavorite: filter.onlyFavorites, id: "wardrobe-favorites") {
                filter.onlyFavorites.toggle()
            }
        }
    }

    @ViewBuilder private var emptyState: some View {
        VStack(spacing: 12) {
            if items.isEmpty {
                Text("wardrobe.emptyState").font(.headline).foregroundStyle(Palette.ink)
                EmptyWardrobeHint()
                Button("wardrobe.emptyAction") { onAdd(.wardrobe) }
                    .buttonStyle(InkButtonStyle())
                    .accessibilityIdentifier("wardrobe-empty-add")
            } else {
                Text("common.noResults").font(.headline).foregroundStyle(Palette.ink)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    private func card(for item: Item) -> some View {
        // Il cuore sta sopra il link e non dentro: non deve aprire il dettaglio.
        ZStack(alignment: .topTrailing) {
            Button {
                // Prima la tastiera si chiude, poi si parte. Su iOS 18 il fuoco può risultare spento con la tastiera aperta:
                // la si chiude anche dal sistema.
                isSearching = false
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                DispatchQueue.main.async { openItem = item.id }
            } label: {
                ItemCard(name: item.name, brand: item.brand, colors: item.colors, photo: item.shownPhoto)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("item-card")
            FavoriteButton(isFavorite: item.favorite, id: "item-card-favorite", onPhoto: true) {
                saveFailed = !Saving.attempt(context, logger, "Preferito non salvato") {
                    try WardrobeStore.toggleFavorite(item, in: context)
                }
            }
        }
    }
}
