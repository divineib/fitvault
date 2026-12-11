// file: ChartsView.swift
// what: progress charts for calories, protein, sleep, and weight over the last 7 or 30 days.
//       days with nothing logged are gaps in the line, never zeros. the daily goal shows
//       as a dashed line when one is set. uses apple's charts framework.
// story: us11

import Charts
import SwiftUI

struct ChartsView: View {
    @EnvironmentObject var meals: MealStore
    @EnvironmentObject var sleep: SleepStore
    @EnvironmentObject var weight: WeightStore
    @EnvironmentObject var goals: GoalsStore

    @State private var range: ChartRange = .week

    // the last day on the charts. it moves to the new day at midnight, like the home tab.
    @State private var today = Date()

    var body: some View {
        // worked out once per draw, from the data already loaded in memory
        let allMeals = meals.days.flatMap(\.meals)

        List {
            Section {
                Picker("range", selection: $range) {
                    ForEach(ChartRange.allCases) { range in
                        Text(range.label).tag(range)
                    }
                }
                .pickerStyle(.segmented)
            }

            chartSection(.calories, unit: "kcal",
                         points: ChartSeries.meals(allMeals, metric: .calories, range: range, today: today),
                         goal: goals.goals.calories.map(Double.init))
            chartSection(.protein, unit: "g",
                         points: ChartSeries.meals(allMeals, metric: .protein, range: range, today: today),
                         goal: goals.goals.proteinGrams.map(Double.init))
            chartSection(.sleep, unit: "h",
                         points: ChartSeries.sleep(sleep.entries, range: range, today: today),
                         goal: goals.goals.sleepHours)
            chartSection(.weight, unit: weight.unit.rawValue,
                         points: ChartSeries.weight(weight.entries, unit: weight.unit, range: range, today: today),
                         goal: nil, startsAtZero: false)
        }
        .navigationTitle("progress")
        .onAppear { today = Date() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = Date()
        }
    }

    // one chart with its title and how many days have data
    private func chartSection(_ metric: ChartMetric, unit: String, points: [DayPoint], goal: Double?,
                              startsAtZero: Bool = true) -> some View {
        Section {
            ProgressChart(points: points, unit: unit, goal: goal, range: range, startsAtZero: startsAtZero)
                .frame(height: 180)
                .padding(.vertical, 4)
        } header: {
            HStack {
                Text(metric.title)
                Spacer()
                Text("\(ChartSeries.loggedDays(points)) of \(points.count) days logged")
                    .textCase(nil)
            }
        }
    }
}

// a line chart where each run of logged days is its own line, so missing days are gaps
struct ProgressChart: View {
    let points: [DayPoint]
    let unit: String
    let goal: Double?
    let range: ChartRange
    // weight changes are small next to the number itself, so its chart zooms in instead of starting at 0
    var startsAtZero = true

    // the days with a date under them: every day, or every 7th day, always including today
    private var labeledDays: [Date] {
        let step = range == .week ? 1 : 7
        return points.reversed().enumerated().filter { $0.offset % step == 0 }.map { $0.element.day }
    }

    var body: some View {
        let runs = ChartSeries.segments(points)

        Chart {
            ForEach(Array(runs.enumerated()), id: \.offset) { index, run in
                ForEach(run) { point in
                    LineMark(
                        x: .value("day", point.day),
                        y: .value(unit, point.value ?? 0)
                    )
                    .foregroundStyle(by: .value("run", "run \(index)"))
                    PointMark(
                        x: .value("day", point.day),
                        y: .value(unit, point.value ?? 0)
                    )
                    .symbolSize(range == .week ? 40 : 15)
                }
            }
            if let goal {
                RuleMark(y: .value("goal", goal))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(.secondary)
                    .annotation(position: .top, alignment: .leading) {
                        Text("goal").font(.caption2).foregroundStyle(.secondary)
                    }
            }
        }
        // every run uses the same color; the runs only exist to break the line at gaps
        .chartForegroundStyleScale(range: Array(repeating: Color.accentColor, count: max(runs.count, 1)))
        .chartLegend(.hidden)
        .chartYScale(domain: .automatic(includesZero: startsAtZero))
        // always show the whole range, so empty days at either end are visible too
        // the padding keeps the first and last dots inside the chart
        .chartXScale(domain: (points.first?.day ?? Date())...(points.last?.day ?? Date()),
                     range: .plotDimension(padding: 16))
        .chartXAxis {
            AxisMarks(preset: .aligned, values: labeledDays) { value in
                AxisGridLine()
                AxisValueLabel(anchor: .top) {
                    if let day = value.as(Date.self) {
                        // short lowercase dates, like "dec 4"
                        Text(day.formatted(.dateTime.month(.abbreviated).day()).lowercased())
                    }
                }
            }
        }
        .overlay {
            if ChartSeries.loggedDays(points) == 0 {
                Text("nothing logged in this range yet")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityLabel("\(ChartSeries.loggedDays(points)) of \(points.count) days logged")
    }
}
