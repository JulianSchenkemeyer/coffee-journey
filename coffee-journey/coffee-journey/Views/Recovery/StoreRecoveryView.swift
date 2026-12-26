//
//  StoreRecoveryView.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI


/// Shown instead of the app when the store cannot be opened.
/// Nothing on this screen changes or deletes data.
struct StoreRecoveryView: View {
    let error: any Error
    let files: [URL]
    /// Returns whether the store is open now. If so, the app replaces this screen.
    let retry: () -> Bool

    @State private var failedRetries = 0
    @State private var coreDataLog: String?

    private var content: (title: String, description: String) {
        (error as? any PresentableError)?.content
            ?? (title: "Your Data Can't Be Opened", description: error.localizedDescription)
    }

    private var details: String {
        let description = (error as? StoreOpeningError)?.technicalDetails ?? String(reflecting: error)
        return [description, coreDataLog].compactMap(\.self).joined(separator: "\n\n")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                ContentUnavailableView(
                    content.title,
                    systemImage: CJSymbol.Problem.storeUnavailable,
                    description: Text(content.description)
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
            guard case .openFailed(_, let startedAt) = error as? StoreOpeningError else { return }
            coreDataLog = await StoreOpeningError.coreDataLog(since: startedAt)
        }
    }
}

#if DEBUG

#Preview("Cannot be opened") {
    StoreRecoveryView(
        error: StoreOpeningError.openFailed(CocoaError(.fileReadCorruptFile), startedAt: .now),
        files: [URL(filePath: "/tmp/default.store")],
        retry: { false }
    )
}

#Preview("Cannot be copied") {
    StoreRecoveryView(
        error: StoreOpeningError.copyFailed(CocoaError(.fileWriteOutOfSpace)),
        files: [URL(filePath: "/tmp/default.store")],
        retry: { false }
    )
}

#endif
