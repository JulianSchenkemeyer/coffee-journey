//
//  FoldAwareColumns.swift
//  coffee-journey
//

import SwiftUI


extension GeometryProxy {
    /// The horizontal span of an active vertical fold, such as on a partially open iPhone Duo
    /// held like a book, in this view's coordinates. Nil while there is none.
    ///
    /// Only the span is read: the fold's vertical position moves with scrolling, and a value
    /// that changes on every frame would redo the layout on every frame. A horizontal fold,
    /// as on the inner display held upright, runs across the scrolling content instead and
    /// is left alone, like the system does for scroll views.
    nonisolated var verticalFoldSpan: ClosedRange<CGFloat>? {
        // Folds are reported from iOS 27.1, and no earlier device has one.
        guard #available(iOS 27.1, *),
              let fold = reservedRegions(kind: .division).first(where: { $0.frame.height > $0.frame.width })
        else { return nil }
        return fold.frame.minX...fold.frame.maxX
    }
}


/// Two top-aligned columns side by side. While a vertical fold crosses them, the leading
/// column ends where the fold starts and the trailing one starts where it ends, so the fold
/// stays free of content. Otherwise the columns share the width evenly with `spacing`
/// between them. Each column stacks its content with the same spacing.
struct FoldAwareColumns<Leading: View, Trailing: View>: View {
    /// From `verticalFoldSpan`, read in a view that starts at the same x as this one.
    let fold: ClosedRange<CGFloat>?
    var spacing: CGFloat
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    var body: some View {
        // The stacks make each column one subview, whatever the caller passes in.
        FoldSplitLayout(fold: fold, spacing: spacing) {
            VStack(spacing: spacing) { leading }
            VStack(spacing: spacing) { trailing }
        }
    }
}


/// Places two subviews side by side within the proposed width. The widths come from the
/// proposal rather than a measured size, so the columns follow the space they're offered.
private struct FoldSplitLayout: Layout {
    let fold: ClosedRange<CGFloat>?
    let spacing: CGFloat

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
        if let fold, fold.lowerBound > 0, fold.upperBound < width {
            return (CGRect(x: 0, y: 0, width: fold.lowerBound, height: 0),
                    CGRect(x: fold.upperBound, y: 0, width: width - fold.upperBound, height: 0))
        }
        let column = max((width - spacing) / 2, 0)
        return (CGRect(x: 0, y: 0, width: column, height: 0),
                CGRect(x: column + spacing, y: 0, width: column, height: 0))
    }
}
