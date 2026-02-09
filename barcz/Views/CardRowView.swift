import SwiftUI

/// A full-width card with barcode preview.
struct CardRowView: View {
    let card: BarcodeCard
    @State private var isPressed = false

    private var cardColor: Color {
        CardColor.named(card.colorName).color
    }

    var body: some View {
        VStack(spacing: 12) {
            // Header: name + pin icon
            HStack {
                Text(card.name)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                Spacer()
                if card.isFavorite {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .transition(.scale.combined(with: .opacity))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Pinned card")
                }
            }

            // Barcode preview
            if let image = BarcodeGenerator.generate(value: card.barcodeValue, type: card.barcodeType, size: CGSize(width: 400, height: 120)) {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(height: card.barcodeType.isLinear ? 60 : 80)
                    .padding(.vertical, 6)
                    .transition(.opacity)
            }

            // Footer: type badge + value
            HStack(spacing: 8) {
                Image(systemName: card.barcodeType.systemImage)
                    .font(.caption2)
                Text(card.barcodeType.displayName)
                    .font(.caption)
                    .fontWeight(.medium)
                Spacer()
                Text(card.barcodeValue)
                    .font(.system(.caption2, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundStyle(.white.opacity(0.85))
        }
        .padding(16)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    cardColor,
                    cardColor.opacity(0.80)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: cardColor.opacity(0.35), radius: 12, x: 0, y: 6)
        .scaleEffect(isPressed ? 0.97 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isPressed)
        .onLongPressGesture(
            minimumDuration: 0.1,
            perform: {},
            onPressingChanged: { pressing in
                isPressed = pressing
            }
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(card.name)
        .accessibilityHint("\(card.barcodeType.displayName): \(card.barcodeValue)")
    }
}
