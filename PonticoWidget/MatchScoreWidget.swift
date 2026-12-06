import SwiftUI
import WidgetKit

struct MatchScoreEntry: TimelineEntry {
    let date: Date
    let snapshot: MatchSnapshot

    var relevance: TimelineEntryRelevance? {
        if snapshot.isActive {
            return TimelineEntryRelevance(score: 100, duration: 4 * 60 * 60)
        }
        return TimelineEntryRelevance(score: 0)
    }
}

struct MatchScoreProvider: TimelineProvider {
    func placeholder(in context: Context) -> MatchScoreEntry {
        MatchScoreEntry(date: .now, snapshot: previewSnapshot)
    }

    func getSnapshot(in context: Context, completion: @escaping (MatchScoreEntry) -> Void) {
        completion(MatchScoreEntry(date: .now, snapshot: SharedScoreStore.load() ?? previewSnapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MatchScoreEntry>) -> Void) {
        let snapshot = SharedScoreStore.load() ?? .empty
        let entry = MatchScoreEntry(date: .now, snapshot: snapshot)

        if snapshot.isActive {
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: .now) ?? .now.addingTimeInterval(900)
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
        } else {
            completion(Timeline(entries: [entry], policy: .never))
        }
    }

    private var previewSnapshot: MatchSnapshot {
        MatchSnapshot(
            profile: ScoreProfile.tennis.rawValue,
            sportTitle: "Tennis",
            isActive: true,
            homePrimary: "40",
            awayPrimary: "30",
            matchDetail: "4–3 · 1–0",
            updatedAt: .now
        )
    }
}

struct MatchScoreWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let snapshot: MatchSnapshot

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                rectangularView
            case .accessoryInline:
                inlineView
            default:
                rectangularView
            }
        }
        .widgetURL(URL(string: "pontico://score"))
    }

    private var rectangularView: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(spacing: 4) {
                Image(systemName: sportSymbol)
                    .font(.title3.weight(.semibold))
                Text(snapshot.sportTitle)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(.secondary)
            .frame(width: 52, alignment: .center)

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 16) {
                    scoreColumn(label: "You", value: snapshot.homePrimary, tint: .blue)
                    scoreColumn(label: "Away", value: snapshot.awayPrimary, tint: .red)
                }

                Text(snapshot.isActive ? snapshot.matchDetail : "No match")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .containerBackground(for: .widget) {
            Color(white: 0.12)
        }
    }

    private var inlineView: some View {
        Text("\(snapshot.homePrimary)–\(snapshot.awayPrimary) · \(snapshot.sportTitle)")
            .containerBackground(for: .widget) { Color.clear }
    }

    private func scoreColumn(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.55)
                .lineLimit(1)
        }
    }

    private var sportSymbol: String {
        ScoreProfile(rawValue: snapshot.profile)?.symbolName ?? "sportscourt"
    }
}

struct MatchScoreWidget: Widget {
    let kind = SharedScoreStore.widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MatchScoreProvider()) { entry in
            MatchScoreWidgetView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Match Score")
        .description("Live score from your current Pontico match.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

#Preview(as: .accessoryRectangular) {
    MatchScoreWidget()
} timeline: {
    MatchScoreEntry(
        date: .now,
        snapshot: MatchSnapshot(
            profile: ScoreProfile.tennis.rawValue,
            sportTitle: "Tennis",
            isActive: true,
            homePrimary: "40",
            awayPrimary: "30",
            matchDetail: "4–3 · 1–0",
            updatedAt: .now
        )
    )
}
