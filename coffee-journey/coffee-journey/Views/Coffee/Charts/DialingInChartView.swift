//
//  DialingInChartView.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI
import Charts
#if DEBUG
import CoffeeSampleData
#endif


// How a recipe's brews moved toward balanced and clean, one point per brew.
struct DialingInChartView: View {
    // Below this, the line doesn't show a direction yet.
    static let minimumBrews = 3
    // Beyond this, the chart scrolls instead of squeezing the points together.
    static let visibleBrews = 15

    let progress: DialingInProgress

    @State private var interaction: DialingInChartInteraction
    // Room for the axis labels, added to a fixed plot height so large text doesn't squeeze the plot.
    @ScaledMetric(relativeTo: .caption2) private var axisTextHeight = 50

    // Starts at the latest brews. Give the view a new identity when the brew count changes
    // (`.id(brews.count)`): a row that first appears in the same update as a scroll change
    // keeps the old position, so resetting `scrollPosition` in place leaves the rows misaligned.
    init(progress: DialingInProgress) {
        self.progress = progress
        _interaction = State(initialValue: DialingInChartInteraction(brewCount: progress.points.count))
    }

    var body: some View {
        if progress.points.count < Self.minimumBrews {
            Text("Brew this recipe a few more times to see your progress.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 120)
        } else {
            let tasteEntries = progress.points.map { DialingInChartEntry(point: $0, value: $0.taste, average: $0.tasteAverage) }
            let clarityEntries = progress.points.compactMap { point in
                point.clarity.flatMap { clarity in
                    point.clarityAverage.map { DialingInChartEntry(point: point, value: clarity, average: $0) }
                }
            }

            VStack(alignment: .leading, spacing: 16) {
                DialingInChartHeader(progress: progress, interaction: interaction)

                DialingInChartRow(progress: progress, entries: tasteEntries, interaction: interaction,
                    title: "Taste", labels: [1: "Sour", 3: "Balanced", 5: "Bitter"],
                    showsXAxis: clarityEntries.isEmpty, height: 130 + axisTextHeight)

                if !clarityEntries.isEmpty {
                    // Keeps the taste labels (Sour at the bottom) from reading as part of the clarity row.
                    Divider()

                    DialingInChartRow(progress: progress, entries: clarityEntries, interaction: interaction,
                        title: "Clarity", labels: [1: "Flat", 3: "Clean", 5: "Harsh"],
                        showsXAxis: true, height: 80 + axisTextHeight)
                }
            }
            // A scrolling chart exposes only a few of its marks, so VoiceOver gets one line per brew instead.
            .accessibilityRepresentation {
                VStack {
                    ForEach(progress.points) { point in
                        Text("\(accessibilityLabel(for: point)): \(point.summary)")
                    }
                }
            }
        }
    }

    private func accessibilityLabel(for point: DialingInProgress.Point) -> String {
        progress.refillMarkers.contains(point.number) ? "Brew \(point.number), after refill" : "Brew \(point.number)"
    }
}


private struct DialingInChartEntry: Identifiable {
    let point: DialingInProgress.Point
    let value: Int
    let average: Double

    var id: Int { point.number }
}


// What a finger on the chart changes, shared by both rows and the header. It is an observable
// object so that only the views that read a value update with it. Rebuilding the marks for every
// movement is too slow to follow a finger.
@Observable
private final class DialingInChartInteraction {
    let brewCount: Int
    private(set) var selectedBrew: Int?
    // Brews near the visible window. Only these get marks, so the cost doesn't grow with the history.
    private(set) var loadedBrews: ClosedRange<Int>

    // Leading edge of the visible window.
    var scrollPosition: Double {
        didSet {
            let loaded = Self.loadedBrews(at: scrollPosition)
            if loaded != loadedBrews { loadedBrews = loaded }
        }
    }

    // Shows the latest brews first; earlier ones are a scroll away.
    init(brewCount: Int) {
        let start = Double(brewCount - min(brewCount, DialingInChartView.visibleBrews)) + 0.5
        self.brewCount = brewCount
        scrollPosition = start
        loadedBrews = Self.loadedBrews(at: start)
    }

    // The chart reports a position between brews for every movement of the finger.
    func select(at position: Double?) {
        let brew = position.map { Int($0.rounded()) }.flatMap { (1...max(brewCount, 1)).contains($0) ? $0 : nil }
        if brew != selectedBrew { selectedBrew = brew }
    }

    // Moves in steps of a whole window, with at least one more window on either side.
    private static func loadedBrews(at position: Double) -> ClosedRange<Int> {
        let window = DialingInChartView.visibleBrews
        let start = Int((position / Double(window)).rounded(.down)) * window
        return (start - window)...(start + 3 * window)
    }
}


// The selected brew's details, or the legend while nothing is selected.
private struct DialingInChartHeader: View {
    let progress: DialingInProgress
    let interaction: DialingInChartInteraction

    @ScaledMetric(relativeTo: .caption) private var markerHeight = 11

    var body: some View {
        Group {
            if let number = interaction.selectedBrew, progress.points.indices.contains(number - 1) {
                let point = progress.points[number - 1]
                Text("Brew \(point.number), \(point.date, format: .dateTime.day().month()): \(point.summary)")
            } else {
                HStack(spacing: 12) {
                    Label("Good", systemImage: "circle.fill")
                        .labelStyle(LegendLabelStyle(color: .semanticPositive))
                    Label("Bad", systemImage: "circle")
                        .labelStyle(LegendLabelStyle(color: .semanticNegative))
                    if !progress.refillMarkers.isEmpty {
                        Label {
                            Text("Refill")
                        } icon: {
                            Path { path in
                                path.move(to: CGPoint(x: 0.5, y: 0))
                                path.addLine(to: CGPoint(x: 0.5, y: markerHeight))
                            }
                            .stroke(style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                            .frame(width: 1, height: markerHeight)
                        }
                        .labelStyle(LegendLabelStyle(color: .secondary))
                    }
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}


private struct DialingInChartRow: View {
    let progress: DialingInProgress
    let entries: [DialingInChartEntry]
    @Bindable var interaction: DialingInChartInteraction
    let title: String
    let labels: [Int: String]
    let showsXAxis: Bool
    let height: CGFloat

    // Both rows get the same label width, so their plot areas line up on the shared x axis.
    @ScaledMetric(relativeTo: .caption2) private var yLabelWidth = 56

    var body: some View {
        let brewCount = progress.points.count
        let domainEnd = Double(brewCount) + 0.5
        let loadedBrews = interaction.loadedBrews

        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline.weight(.semibold))

            Chart {
                RectangleMark(
                    xStart: .value("Brew", 0.5),
                    xEnd: .value("Brew", domainEnd),
                    yStart: .value(title, 2.5),
                    yEnd: .value(title, 3.5)
                )
                .foregroundStyle(Color.accentColor.opacity(0.12))

                // Between the last brew of the old bag and the first of the new one.
                ForEach(progress.refillMarkers.filter(loadedBrews.contains), id: \.self) { number in
                    RuleMark(x: .value("Brew", Double(number) - 0.5))
                        .foregroundStyle(Color.secondary)
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                }

                ForEach(entries.filter { loadedBrews.contains($0.id) }) { entry in
                    LineMark(
                        x: .value("Brew", Double(entry.point.number)),
                        y: .value(title, entry.average),
                        series: .value("Series", "Average")
                    )
                    .foregroundStyle(Color.gray.opacity(0.3))
                    .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round))
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Brew", Double(entry.point.number)),
                        y: .value(title, entry.value),
                        series: .value("Series", "Brews")
                    )
                    .foregroundStyle(Color.gray.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 1))

                    PointMark(
                        x: .value("Brew", Double(entry.point.number)),
                        y: .value(title, entry.value)
                    )
                    .foregroundStyle(entry.point.rating == .thumbsUp ? Color.semanticPositive : Color.semanticNegative)
                    .symbolSize(60)
                    // Filled vs. hollow, so the rating doesn't rely on color alone.
                    .symbol(entry.point.rating == .thumbsUp
                            ? AnyChartSymbolShape(.circle)
                            : AnyChartSymbolShape(.circle.strokeBorder(lineWidth: 2)))
                }
            }
            .chartXScale(domain: 0.5...domainEnd)
            .chartYScale(domain: 0.5...5.5)
            .chartXAxis {
                // Explicit values: a stride would start at the domain's 0.5 edge, between brews.
                // No vertical grid lines, so the dashed refill markers stand out.
                AxisMarks(preset: .aligned, values: progress.points.map(\.number).filter(loadedBrews.contains).map(Double.init)) { _ in
                    if showsXAxis {
                        AxisValueLabel(anchor: .top, collisionResolution: .greedy)
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: [1, 3, 5]) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let level = value.as(Int.self), let label = labels[level] {
                            Text(label)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .frame(width: yLabelWidth, alignment: .trailing)
                        }
                    }
                }
            }
            .chartScrollableAxes(brewCount > DialingInChartView.visibleBrews ? .horizontal : [])
            .chartXVisibleDomain(length: Double(min(brewCount, DialingInChartView.visibleBrews)))
            .chartScrollPosition(x: $interaction.scrollPosition)
            .chartXSelection(value: Binding(
                get: { interaction.selectedBrew.map(Double.init) },
                set: { interaction.select(at: $0) }
            ))
            // Not a mark, because changing a mark rebuilds the whole chart.
            .chartBackground { proxy in
                SelectionLine(interaction: interaction, proxy: proxy)
            }
            .chartXAxisLabel(position: .bottom, alignment: .center) {
                // Brews in order, not dates: gaps between days don't matter for dialing in.
                if showsXAxis {
                    Text("Brew number")
                }
            }
            .frame(height: height)
        }
    }
}


private struct SelectionLine: View {
    let interaction: DialingInChartInteraction
    let proxy: ChartProxy

    var body: some View {
        if let number = interaction.selectedBrew,
           let x = proxy.position(forX: Double(number)),
           let plotFrame = proxy.plotFrame {
            GeometryReader { geometry in
                let plot = geometry[plotFrame]
                Rectangle()
                    .fill(Color.accentColor.tertiary)
                    .frame(width: 1, height: plot.height)
                    .position(x: plot.minX + x, y: plot.midY)
            }
        }
    }
}


private extension DialingInProgress.Point {
    // "Balanced, Clean, Good"; clarity is left out when the brew has none.
    var summary: String {
        [
            BrewTaste(rawValue: taste)?.description,
            clarity.flatMap(BrewClarity.init(rawValue:))?.description,
            rating.description
        ]
        .compactMap { $0 }
        .joined(separator: ", ")
    }
}


private struct LegendLabelStyle<S: ShapeStyle>: LabelStyle {
    let color: S

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
                .foregroundStyle(color)
                .imageScale(.small)
            configuration.title
        }
    }
}


#if DEBUG

// Brews one day apart, oldest first. A refill is placed the evening before `refillBefore`.
private func previewProgress(tastes: [Int], clarities: [Int?]? = nil, refillBefore: Int? = nil) -> DialingInProgress {
    let count = tastes.count
    let brews = tastes.enumerated().map { index, taste in
        // Clean when no clarities are given; nil entries stay nil.
        let clarity: Int? = clarities.map { $0[index] } ?? 3
        let isGood = (2...4).contains(taste) && (clarity.map { (2...4).contains($0) } ?? true)
        return Brew(date: DateHelper.daysAgo(count - index - 1, hour: 8, minute: 0), beanAge: nil,
                    amountCoffee: 18, grindSetting: 10, temperature: 94, extractionTime: 30,
                    taste: taste, output: 36, rating: isGood ? .thumbsUp : .thumbsDown,
                    clarity: clarity)
    }
    let refills = refillBefore.map { number in
        [Refill(amount: 250, roastDate: .now, date: DateHelper.daysAgo(count - number + 1, hour: 20, minute: 0))]
    } ?? []
    return DialingInProgress(brews: brews, refills: refills)
}


#Preview("Converging") {
    List {
        Section("Dialing In") {
            DialingInChartView(progress: previewProgress(
                tastes: [1, 1, 2, 5, 2, 4, 2, 3, 4, 3, 3, 2, 3, 3, 4, 3, 3, 3, 3, 3],
                clarities: [1, 2, 2, 5, 2, 4, 3, 3, 4, 3, 3, 2, 3, 3, 3, 3, 3, 3, 4, 3]
            ))
        }
    }
}

#Preview("Refill") {
    List {
        Section("Dialing In") {
            DialingInChartView(progress: previewProgress(
                tastes: [2, 3, 3, 3, 3, 1, 2, 4, 3, 3],
                clarities: [2, 3, 3, 3, 3, 1, 2, 4, 3, 3],
                refillBefore: 6
            ))
        }
    }
}

#Preview("Missing Clarity") {
    List {
        Section("Dialing In") {
            DialingInChartView(progress: previewProgress(
                tastes: [1, 2, 4, 3, 3, 2, 3],
                clarities: [nil, nil, 4, 3, nil, 2, 3]
            ))
        }
    }
}

#Preview("Too Few Brews") {
    List {
        Section("Dialing In") {
            DialingInChartView(progress: previewProgress(tastes: [2, 3]))
        }
    }
}

#endif
