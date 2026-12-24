//
//  FoldAwareColumns.swift
//  coffee-journey
//

import SwiftUI


/// Two top-aligned columns side by side. While a vertical fold crosses them, such as on a
/// partially open iPhone Duo held like a book, the leading column ends where the fold starts
/// and the trailing one starts where it ends, so the fold stays free of content.
/// Otherwise the columns share the width evenly with `spacing` between them.
struct FoldAwareColumns<Leading: View, Trailing: View>: View {
    var spacing: CGFloat = 24
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    /// The active vertical fold within this view, in its own coordinates.
    @State private var fold: CGRect?

    var body: some View {
        FoldSplitLayout(fold: fold, spacing: spacing) {
            leading
            trailing
        }
        // Only active divisions count, so the fully open layout stays as it is.
        .onGeometryChange(for: CGRect?.self) { proxy in
            FoldSplitLayout.verticalFold(in: proxy)
        } action: { fold = $0 }
    }
}


/// Places two subviews side by side within the proposed width. The widths come from the
/// proposal rather than a measured size, so the columns follow the space they're offered.
/// Use it directly when a view splits only while folded, as `HighlightsSection` does.
struct FoldSplitLayout: Layout {
    let fold: CGRect?
    let spacing: CGFloat

    /// Folds are reported from iOS 27.1, and no earlier device has one. A horizontal fold,
    /// as on the inner display held upright, runs across the scrolling content instead
    /// and is left alone, like the system does for scroll views.
    nonisolated static func verticalFold(in proxy: GeometryProxy) -> CGRect? {
        guard #available(iOS 27.1, *) else { return nil }
        return proxy.reservedRegions(kind: .division)
            .first { $0.frame.height > $0.frame.width }?
            .frame
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 2 else { return .zero }
        let width = proposal.width ?? subviews.reduce(spacing) { $0 + $1.sizeThatFits(.unspecified).width }
        let columns = columnFrames(in: width)
        let height = max(subviews[0].sizeThatFits(ProposedViewSize(width: columns.leading.width, height: nil)).height,
                         subviews[1].sizeThatFits(ProposedViewSize(width: columns.trailing.width, height: nil)).height)
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let columns = columnFrames(in: bounds.width)
        for (subview, column) in zip(subviews, [columns.leading, columns.trailing]) {
            subview.place(at: CGPoint(x: bounds.minX + column.minX, y: bounds.minY),
                          proposal: ProposedViewSize(width: column.width, height: nil))
        }
    }

    /// Splits around the fold when it leaves room on both sides, and evenly otherwise.
    /// Both frames start at zero, so `placeSubviews` adds the bounds origin.
    private func columnFrames(in width: CGFloat) -> (leading: CGRect, trailing: CGRect) {
        if let fold, fold.minX > 0, fold.maxX < width {
            return (CGRect(x: 0, y: 0, width: fold.minX, height: 0),
                    CGRect(x: fold.maxX, y: 0, width: width - fold.maxX, height: 0))
        }
        let column = max((width - spacing) / 2, 0)
        return (CGRect(x: 0, y: 0, width: column, height: 0),
                CGRect(x: column + spacing, y: 0, width: column, height: 0))
    }
}
