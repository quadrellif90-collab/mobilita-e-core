import WidgetKit
import SwiftUI
import UIKit

private let widgetGroup = "group.com.organizationName.Mobilit--e-Core.shared"
private let widgetTint = Color(red: 0.06, green: 0.42, blue: 0.42)

struct Scheda_di_oggiEntry: TimelineEntry {
    let date: Date
    let title: String
    let minutes: Int
    let isRest: Bool
    let nextDay: String
    let isDeload: Bool
    let hasData: Bool

    static func read(at date: Date) -> Scheda_di_oggiEntry {
        let defaults = UserDefaults(suiteName: widgetGroup)
        let title = defaults?.string(forKey: "todayTitle") ?? ""

        return Scheda_di_oggiEntry(
            date: date,
            title: title,
            minutes: defaults?.integer(forKey: "todayMinutes") ?? 0,
            isRest: defaults?.bool(forKey: "todayRest") ?? true,
            nextDay: defaults?.string(forKey: "todayNextDay") ?? "",
            isDeload: defaults?.bool(forKey: "todayDeload") ?? false,
            hasData: defaults?.object(forKey: "todayTitle") != nil
        )
    }
}

struct Scheda_di_oggiProvider: TimelineProvider {
    func placeholder(in context: Context) -> Scheda_di_oggiEntry {
        Scheda_di_oggiEntry(
            date: Date(),
            title: "Core solido",
            minutes: 28,
            isRest: false,
            nextDay: "",
            isDeload: false,
            hasData: true
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (Scheda_di_oggiEntry) -> Void) {
        completion(Scheda_di_oggiEntry.read(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Scheda_di_oggiEntry>) -> Void) {
        let entry = Scheda_di_oggiEntry.read(at: Date())
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct Scheda_di_oggiEntryView: View {
    var entry: Scheda_di_oggiEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("OGGI")
                    .font(.caption2.weight(.bold))
                    .kerning(1.1)
                    .foregroundStyle(widgetTint)

                if entry.isDeload {
                    Text("SCARICO")
                        .font(.system(size: 9, weight: .bold))
                        .kerning(0.6)
                        .foregroundStyle(widgetTint)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(widgetTint.opacity(0.15), in: Capsule())
                }

                Spacer(minLength: 0)

                Image(systemName: "figure.flexibility")
                    .font(.caption)
                    .foregroundStyle(widgetTint)
            }

            Spacer(minLength: 0)

            if !entry.hasData {
                Text("Scheda di oggi")
                    .font(.title3.bold())
                Text("Apri l'app e assegna una scheda al programma settimanale.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if entry.isRest {
                Text("Oggi riposo")
                    .font(.title3.bold())
                Text(entry.nextDay.isEmpty
                    ? "Nessuna scheda in programma."
                    : "Prossimo allenamento: \(entry.nextDay)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(entry.title)
                    .font(.title3.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text("circa \(entry.minutes) min")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("Tocca per aprire il player")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(widgetTint)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(URL(string: "mobilitacore://today"))
        .containerBackground(for: .widget) {
            Color(uiColor: .secondarySystemGroupedBackground)
        }
    }
}

struct Scheda_di_oggiWidget: Widget {
    let kind: String = "com.organizationName.Mobilit--e-Core.schedadioggi.widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Scheda_di_oggiProvider()) { entry in
            Scheda_di_oggiEntryView(entry: entry)
        }
        .configurationDisplayName("Scheda di oggi")
        .description("La scheda di oggi del programma settimanale, con i minuti e il riposo.")
        .supportedFamilies([.systemMedium])
    }
}

@main
struct Scheda_di_oggiBundle: WidgetBundle {
    var body: some Widget {
        Scheda_di_oggiWidget()
    }
}
