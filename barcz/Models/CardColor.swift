import SwiftUI

enum CardColor: String, CaseIterable, Identifiable {
    case blue, indigo, purple, pink, red, orange, yellow, green, teal, gray

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .blue:   .blue
        case .indigo: .indigo
        case .purple: .purple
        case .pink:   .pink
        case .red:    .red
        case .orange: .orange
        case .yellow: .yellow
        case .green:  .green
        case .teal:   .teal
        case .gray:   .gray
        }
    }

    var displayName: String { rawValue.capitalized }

    static func named(_ name: String) -> CardColor {
        CardColor(rawValue: name) ?? .blue
    }
}
