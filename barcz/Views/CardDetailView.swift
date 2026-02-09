import SwiftUI
import SwiftData
import UIKit

struct CardDetailView: View {
    @Bindable var card: BarcodeCard
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var previousBrightness: CGFloat = 0.5
    @State private var showingEdit = false
    @State private var showingDeleteConfirm = false
    @State private var showingShare = false
    @State private var copied = false
    @State private var showBrightnessNotification = false

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(.systemBackground),
                    Color(.systemBackground).opacity(0.95)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    barcodeCard
                    infoSection
                    actionsSection
                }
                .padding()
            }
            .navigationTitle(card.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { showingEdit = true }
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showingEdit) {
                CardFormView(editing: card)
            }
            .confirmationDialog("Delete Card", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    modelContext.delete(card)
                    dismiss()
                }
            } message: {
                Text("Are you sure you want to delete \"\(card.name)\"?")
            }
            .onAppear {
                if let screen = currentScreen {
                    previousBrightness = screen.brightness
                    if screen.brightness < 1.0 {
                        screen.brightness = 1.0
                        showBrightnessNotification = true
                    }
                }
            }
            .onDisappear {
                currentScreen?.brightness = previousBrightness
            }

            // Brightness notification banner — top, non-blocking
            if showBrightnessNotification {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "sun.max.fill")
                            .foregroundStyle(.orange)
                        Text("Brightness boosted for scanning")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Spacer()
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) { showBrightnessNotification = false }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityLabel("Close notification")
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(12)

                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showingShare) {
            ShareSheet(text: CardShareManager.shareText(from: card))
        }
    }

    /// Resolve the UIScreen through the active window scene.
    private var currentScreen: UIScreen? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?
            .screen
    }

    // MARK: - Barcode Card

    private var barcodeCard: some View {
        VStack(spacing: 16) {
            BarcodeImageView(value: card.barcodeValue, type: card.barcodeType)
                .frame(maxHeight: card.barcodeType.isLinear ? 140 : 260)
                .padding(.horizontal)

            if card.barcodeType.fallbackType != nil {
                Text("Displayed as \(card.barcodeType.fallbackType!.displayName) — original type: \(card.barcodeType.displayName)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.white,
                    Color.white.opacity(0.98)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }

    // MARK: - Info

    private var infoSection: some View {
        VStack(spacing: 14) {
            infoRow("Type", value: card.barcodeType.displayName, icon: card.barcodeType.systemImage)

            Button {
                UIPasteboard.general.string = card.barcodeValue
                withAnimation(.easeInOut(duration: 0.2)) { copied = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    withAnimation(.easeInOut(duration: 0.2)) { copied = false }
                }
            } label: {
                HStack {
                    Label(card.barcodeValue, systemImage: "number")
                        .font(.system(.body, design: .monospaced))
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .foregroundStyle(copied ? .green : .accentColor)
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .tint(.primary)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Barcode value")
            .accessibilityHint(copied ? "Copied to clipboard" : "Double tap to copy")

            if !card.notes.isEmpty {
                infoRow("Notes", value: card.notes, icon: "note.text")
            }

            if let expiryDate = card.expiryDate {
                let expiryText = expiryDate.formatted(date: .abbreviated, time: .omitted)
                let isExpired = card.isExpired
                let icon = isExpired ? "exclamationmark.triangle.fill" : "calendar"
                let color: Color = isExpired ? .red : .primary

                infoRow("Expires", value: expiryText, icon: icon)
                    .foregroundStyle(color)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Expiry date: \(expiryText)")
                    .accessibilityHint(isExpired ? "Card has expired" : "")
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(.systemBackground).opacity(0.8),
                    Color(.systemBackground).opacity(0.6)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color(uiColor: .separator).opacity(0.3), lineWidth: 0.5)
        )
    }

    private func infoRow(_ label: String, value: String, icon: String) -> some View {
        HStack {
            Label(label, systemImage: icon)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
        }
        .font(.subheadline)
    }

    // MARK: - Actions

    private var actionsSection: some View {
        VStack(spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    card.isFavorite.toggle()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: card.isFavorite ? "pin.slash" : "pin")
                    Text(card.isFavorite ? "Unpin Card" : "Pin Card")
                }
                .frame(maxWidth: .infinity)
                .fontWeight(.semibold)
                .padding(12)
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
            .accessibilityLabel(card.isFavorite ? "Unpin card" : "Pin card")
            .accessibilityHint("Double tap to \(card.isFavorite ? "unpin" : "pin") this card")

            Button {
                showingShare = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up")
                    Text("Share Card")
                }
                .frame(maxWidth: .infinity)
                .fontWeight(.semibold)
                .padding(12)
                .foregroundStyle(.white)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.green.opacity(0.8),
                            Color.green.opacity(0.6)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Share card")
            .accessibilityHint("Double tap to share this card")

            Button(role: .destructive) {
                showingDeleteConfirm = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                    Text("Delete Card")
                }
                .frame(maxWidth: .infinity)
                .fontWeight(.semibold)
                .padding(12)
                .foregroundStyle(.white)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.red.opacity(0.8),
                            Color.red.opacity(0.6)
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Delete card")
            .accessibilityHint("Double tap to delete this card permanently")
        }
    }
}
