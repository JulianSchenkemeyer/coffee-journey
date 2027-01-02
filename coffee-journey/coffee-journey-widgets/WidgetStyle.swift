//
//  WidgetStyle.swift
//  coffee-journey-widgets
//

import SwiftUI


extension ShapeStyle where Self == Color {
    /// Darker than `.secondary`, which is hard to read at this size in light mode.
    static var widgetLabel: Color { .primary.opacity(0.6) }
}


/// A short text that replaces the content of a widget.
struct WidgetMessage: View {
    private let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.widgetLabel)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}


/// The warm corner light of the app's screens, sized for a widget.
struct WidgetCornerLight: View {
    var body: some View {
        Color(.secondarySystemGroupedBackground)
            .overlay {
                LinearGradient(colors: [Color(.roastMedium).opacity(0.10), Color(.roastMedium).opacity(0.02)],
                               startPoint: .top, endPoint: .bottom)
            }
            .overlay {
                RadialGradient(colors: [Color(.accent).opacity(0.18), .clear],
                               center: .topLeading, startRadius: 0, endRadius: 260)
            }
    }
}
