import SwiftUI
import SwiftData

struct CardListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BarcodeCard.createdAt, order: .reverse) private var cards: [BarcodeCard]
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var showingAddCard = false
    @State private var showExpiredCards = false
    @State private var selectedTab: CardCategory = .favorites

    private var filtered: [BarcodeCard] {
        guard !searchText.isEmpty else { return sorted }
        let query = searchText.lowercased()
        return sorted.filter {
            $0.name.lowercased().contains(query) ||
            $0.barcodeValue.lowercased().contains(query) ||
            $0.barcodeType.displayName.lowercased().contains(query)
        }
    }

    /// Sort by category, then by recency within each.
    private var sorted: [BarcodeCard] {
        cards.sorted { a, b in
            let categoryOrder: [CardCategory] = [.favorites, .saved, .temporary]
            let aIndex = categoryOrder.firstIndex(of: a.category) ?? 999
            let bIndex = categoryOrder.firstIndex(of: b.category) ?? 999

            if aIndex != bIndex {
                return aIndex < bIndex
            }
            return a.createdAt > b.createdAt
        }
    }

    /// Cards for the selected tab.
    private var tabCards: [BarcodeCard] {
        let categoryCards = filtered.filter { $0.category == selectedTab }
        
        // For temporary tab, filter expired unless toggled
        if selectedTab == .temporary && !showExpiredCards {
            return categoryCards.filter { !$0.isExpired }
        }
        return categoryCards
    }

    /// Count of expired cards.
    private var expiredCardCount: Int {
        filtered.filter { $0.category == .temporary && $0.isExpired }.count
    }

    private let columns = [GridItem(.flexible(), spacing: 0)]

    var body: some View {
        NavigationStack {
            ZStack {
                Group {
                    if cards.isEmpty {
                        emptyState
                    } else {
                        cardGrid
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { 
                            withAnimation(.easeInOut(duration: 0.3)) {
                                showingAddCard = true 
                            }
                        } label: {
                            Image(systemName: "plus")
                                .fontWeight(.semibold)
                                .font(.body)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Add card")
                        .accessibilityHint("Double tap to add a new card")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) { 
                                isSearching.toggle() 
                            }
                        } label: {
                            Image(systemName: isSearching ? "xmark" : "magnifyingglass")
                                .fontWeight(.semibold)
                                .font(.body)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(isSearching ? "Close search" : "Search cards")
                        .accessibilityHint("Double tap to \(isSearching ? "close" : "open") search")
                    }
                }

                // Tab bar at bottom
                VStack {
                    Spacer()
                    customTabBar
                }
                .ignoresSafeArea(.keyboard)
            }
            .sheet(isPresented: $showingAddCard) {
                CardFormView()
            }
        }
    }

    private var customTabBar: some View {
        VStack(spacing: 0) {
            if selectedTab == .temporary && expiredCardCount > 0 && showExpiredCards {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { showExpiredCards = false }
                } label: {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Hide expired cards")
                        Spacer()
                    }
                    .font(.subheadline)
                    .padding(10)
                    .background(.green.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .tint(.green)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }

            HStack(spacing: 8) {
                ForEach(CardCategory.allCases, id: \.self) { category in
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            selectedTab = category
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: category.icon)
                                .font(.body)
                                .symbolEffect(.bounce, options: .repeating, value: selectedTab == category)
                            Text(category.displayName)
                                .font(.caption2)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .padding(.horizontal, 6)
                        .foregroundStyle(selectedTab == category ? .white : .secondary)
                        .background(
                            selectedTab == category
                                ? LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color.blue.opacity(0.9),
                                        Color.blue.opacity(0.7)
                                    ]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                : LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color.gray.opacity(0.08),
                                        Color.gray.opacity(0.04)
                                    ]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Category: \(category.displayName)")
                    .accessibilityHint(selectedTab == category ? "Selected" : "Double tap to select")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
        }
        .background(.ultraThinMaterial)
        .border(.separator, width: 0.5)
    }

    // MARK: - Subviews

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Cards Yet", systemImage: "barcode.viewfinder")
                .font(.title2)
                .fontWeight(.semibold)
        } description: {
            Text("Tap + to add your first loyalty card, membership, or barcode.")
                .font(.body)
        } actions: {
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showingAddCard = true
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Card")
                }
                .fontWeight(.semibold)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .foregroundStyle(.white)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.blue.opacity(0.8),
                            Color.blue.opacity(0.6)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Add card")
            .accessibilityHint("Double tap to create a new card")
        }
        .transition(.opacity)
    }

    private var cardGrid: some View {
        ScrollView {
            VStack(spacing: 12) {
                if isSearching {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        TextField("Search \(selectedTab.displayName.lowercased())", text: $searchText)
                            .textFieldStyle(.plain)
                            .autocorrectionDisabled()
                    }
                    .padding(12)
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(.systemBackground).opacity(0.9),
                                Color(.systemBackground).opacity(0.85)
                            ]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(uiColor: .separator).opacity(0.3), lineWidth: 0.5)
                    )
                    .padding(.horizontal)
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .move(edge: .top).combined(with: .opacity)))
                }

                if tabCards.isEmpty && selectedTab == .temporary && expiredCardCount > 0 {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.title2)
                            .foregroundStyle(.orange)
                        Text("No Active Cards")
                            .font(.headline)
                        Text("All temporary cards have expired. Tap 'Show expired cards' below.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxHeight: .infinity)
                    .padding()
                    .transition(.opacity)
                } else if tabCards.isEmpty {
                    ContentUnavailableView {
                        Label("No Cards", systemImage: "barcode")
                    } description: {
                        Text("No \(selectedTab.displayName.lowercased()) yet")
                    }
                    .frame(maxHeight: .infinity)
                    .transition(.opacity)
                } else {
                    VStack(spacing: 12) {
                        ForEach(tabCards) { card in
                            NavigationLink(value: card.id) {
                                CardRowView(card: card)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    card.isFavorite.toggle()
                                } label: {
                                    Label(
                                        card.isFavorite ? "Unpin" : "Pin",
                                        systemImage: card.isFavorite ? "pin.slash" : "pin"
                                    )
                                }
                                Button(role: .destructive) {
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        modelContext.delete(card)
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .transition(.asymmetric(insertion: .scale(scale: 0.95).combined(with: .opacity), removal: .scale(scale: 0.8).combined(with: .opacity)))
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.top, 4)
            .padding(.bottom, 90)
        }
        .navigationDestination(for: UUID.self) { id in
            if let card = cards.first(where: { $0.id == id }) {
                CardDetailView(card: card)
            }
        }
    }
}
