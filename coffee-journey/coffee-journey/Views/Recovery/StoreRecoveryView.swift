//
//  StoreRecoveryView.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI


/// Shown instead of the app when the store cannot be opened.
/// Nothing on this screen changes or deletes data.
struct StoreRecoveryView: View {
    let error: StoreOpeningError
    let files: [URL]
    /// Returns whether the store is open now. If so, the app replaces this screen.
    let retry: () -> Bool

    @State private var failedRetries = 0
    @State private var coreDataLog: String?

    private var details: String {
        [error.technicalDetails, coreDataLog].compactMap(\.self).joined(separator: "\n\n")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                ContentUnavailableView(
                    error.content.title,
                    systemImage: CJSymbol.Problem.storeUnavailable,
                    description: Text(error.content.description)
                )

                VStack(spacing: 12) {
                    Button {
                        if !retry() { failedRetries += 1 }
                    } label: {
                        Label("Try Again", systemImage: CJSymbol.Action.retry)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    if !files.isEmpty {
                        ShareLink(items: files) {
                            Label("Export Data", systemImage: CJSymbol.Action.export)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }

                    if failedRetries > 0 {
                        Text("Attempts without success: \(failedRetries)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .controlSize(.large)

                DisclosureGroup("Technical Details") {
                    Text(details)
                        .font(.footnote.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 8)
                }
            }
            .padding()
        }
        .defaultScrollAnchor(.center, for: .alignment)
        .sensoryFeedback(.error, trigger: failedRetries)
        .task(id: failedRetries) {
            guard case .openFailed(_, let startedAt) = error else { return }
            coreDataLog = await StoreOpeningError.coreDataLog(since: startedAt)
        }
    }
}

#Preview("Cannot be opened") {
    StoreRecoveryView(
        error: .openFailed(CocoaError(.fileReadCorruptFile), startedAt: .now),
        files: [URL(filePath: "/tmp/default.store")],
        retry: { false }
    )
}

#Preview("Cannot be copied") {
    StoreRecoveryView(
        error: .copyFailed(CocoaError(.fileWriteOutOfSpace)),
        files: [URL(filePath: "/tmp/default.store")],
        retry: { false }
    )
}
