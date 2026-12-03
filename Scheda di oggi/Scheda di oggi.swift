import ActivityKit
import AppIntents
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
    @Environment(\.widgetFamily) private var family

    var entry: Scheda_di_oggiEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Text(inlineText)
        case .accessoryCircular:
            circular
        case .accessoryRectangular:
            rectangular
        case .systemSmall:
            small
        default:
            medium
        }
    }

    /// La riga sola della schermata di blocco.
    private var inlineText: String {
        if !entry.hasData { return "Scheda di oggi" }
        if entry.isRest {
            return entry.nextDay.isEmpty ? "Oggi riposo" : "Oggi riposo · \(entry.nextDay)"
        }
        return "\(entry.title) · \(entry.minutes) min"
    }

    /// Il cerchio della schermata di blocco: i minuti oppure il riposo.
    private var circular: some View {
        VStack(spacing: 0) {
            if !entry.hasData || entry.isRest {
                Image(systemName: "figure.flexibility")
                    .font(.title3)
                    .foregroundStyle(widgetTint)
                Text(!entry.hasData ? "oggi" : "riposo")
                    .font(.caption2)
                    .foregroundStyle(widgetTint)
            } else {
                Text("\(entry.minutes)")
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(widgetTint)
                Text("min")
                    .font(.caption2)
                    .foregroundStyle(widgetTint)
            }
        }
        .widgetURL(URL(string: "mobilitacore://today"))
    }

    /// Il riquadro della schermata di blocco, accanto all'ora.
    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Text(entry.isRest ? "OGGI RIPOSO" : "OGGI")
                    .font(.caption2.weight(.bold))
                    .kerning(0.8)
                    .foregroundStyle(widgetTint)

                if entry.isDeload, entry.hasData, !entry.isRest {
                    Text("SCARICO")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(widgetTint)
                }

                Spacer(minLength: 0)
            }

            if !entry.hasData {
                Text("Scheda di oggi")
                    .font(.headline)
                Text("Apri l'app e assegna una scheda.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if entry.isRest {
                Text(entry.nextDay.isEmpty ? "Nessuna scheda in programma" : "Prossimo: \(entry.nextDay)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            } else {
                Text(entry.title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text("circa \(entry.minutes) min · tocca per il player")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(URL(string: "mobilitacore://today"))
    }

    /// Il widget piccolo: la scheda di oggi, i minuti e «Avvia».
    private var small: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Text("OGGI")
                    .font(.caption2.weight(.bold))
                    .kerning(1)
                    .foregroundStyle(widgetTint)

                Spacer(minLength: 0)

                if entry.isDeload {
                    Text("SCARICO")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(widgetTint)
                }
            }

            if !entry.hasData {
                Text("Scheda di oggi")
                    .font(.headline)
                Text("Apri l'app e assegna una scheda.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if entry.isRest {
                Text("Riposo")
                    .font(.title3.bold())
                Text(entry.nextDay.isEmpty ? "Nessuna scheda in programma" : "Prossimo: \(entry.nextDay)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            } else {
                Text(entry.title)
                    .font(.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                Text("\(entry.minutes) min")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 0)

                Text("Avvia")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(widgetTint, in: Capsule())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(URL(string: "mobilitacore://today"))
        .containerBackground(for: .widget) {
            Color(uiColor: .secondarySystemGroupedBackground)
        }
    }

    /// Il widget medio della schermata Home.
    private var medium: some View {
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
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}

// MARK: - Recupero di oggi

struct RecuperoEntry: TimelineEntry {
    let date: Date
    let score: Int
    let title: String
    let hasData: Bool

    static func read(at date: Date) -> RecuperoEntry {
        let defaults = UserDefaults(suiteName: widgetGroup)

        return RecuperoEntry(
            date: date,
            score: defaults?.integer(forKey: "readinessScore") ?? 0,
            title: defaults?.string(forKey: "readinessTitle") ?? "",
            hasData: defaults?.object(forKey: "readinessScore") != nil
        )
    }
}

struct RecuperoProvider: TimelineProvider {
    func placeholder(in context: Context) -> RecuperoEntry {
        RecuperoEntry(date: Date(), score: 78, title: "Puoi spingere", hasData: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (RecuperoEntry) -> Void) {
        completion(RecuperoEntry.read(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RecuperoEntry>) -> Void) {
        let entry = RecuperoEntry.read(at: Date())
        let next = Calendar.current.date(byAdding: .minute, value: 60, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct RecuperoEntryView: View {
    @Environment(\.widgetFamily) private var family

    var entry: RecuperoEntry

    private var tint: Color {
        if entry.score < 45 { return Color(red: 0.90, green: 0.45, blue: 0.15) }
        if entry.score < 70 { return Color(red: 0.85, green: 0.60, blue: 0.15) }
        return Color(red: 0.18, green: 0.50, blue: 0.35)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Text("RECUPERO")
                    .font(.caption2.weight(.bold))
                    .kerning(1)
                    .foregroundStyle(tint)

                Spacer(minLength: 0)

                Image(systemName: "bolt.heart")
                    .font(.caption2)
                    .foregroundStyle(tint)
            }

            if entry.hasData {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(entry.score)")
                        .font(.system(size: family == .systemSmall ? 34 : 40, weight: .bold, design: .rounded))
                        .foregroundStyle(tint)
                        .monospacedDigit()

                    Text("su 100")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Text(entry.title)
                    .font(.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                if family != .systemSmall {
                    Text("Carico, sonno e fastidio degli ultimi giorni: apri l'app per la seduta consigliata.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("Apri l'app")
                    .font(.headline)

                Text("Il recupero compare dopo qualche sessione.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(URL(string: "mobilitacore://today"))
    }
}

struct RecuperoWidget: Widget {
    let kind: String = "com.organizationName.Mobilit--e-Core.recupero.widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RecuperoProvider()) { entry in
            RecuperoEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(uiColor: .secondarySystemGroupedBackground)
                }
        }
        .configurationDisplayName("Recupero di oggi")
        .description("Il punteggio di recupero e il consiglio per la scheda di oggi.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct Scheda_di_oggiBundle: WidgetBundle {
    var body: some Widget {
        Scheda_di_oggiWidget()
        RecuperoWidget()
        PlayerActivityWidget()
    }
}


// MARK: - Sessione in corso (schermata di blocco e Dynamic Island)

private let activityTint = Color(red: 0.06, green: 0.42, blue: 0.42)

/// Gli stessi campi dichiarati nell'app (`Data/PlayerLiveActivity.swift`):
/// i dati passano serializzati fra i due processi, quindi devono coincidere.
struct PlayerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var workoutTitle: String
        var title: String
        var phaseLabel: String
        var setLabel: String
        var nextName: String
        var isPaused: Bool
        var isDeload: Bool
        var countsDown: Bool
        var phaseStart: Date
        var phaseEnd: Date
        var remaining: Int
        var elapsed: Int
    }

    var startedAt: Date
}

struct PlayerActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PlayerActivityAttributes.self) { context in
            PlayerActivityLockView(state: context.state)
                .activityBackgroundTint(Color(uiColor: .secondarySystemGroupedBackground))
                .activitySystemActionForegroundColor(activityTint)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.state.phaseLabel)
                        .font(.caption2.weight(.bold))
                        .kerning(1)
                        .foregroundStyle(activityTint)
                        .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    PlayerActivityTimer(state: context.state, size: 18)
                        .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 10) {
                        Text(context.state.setLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        Spacer(minLength: 0)

                        if !context.state.nextName.isEmpty {
                            Text("Poi: \(context.state.nextName)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: "figure.flexibility")
                    .foregroundStyle(activityTint)
            } compactTrailing: {
                PlayerActivityTimer(state: context.state, size: 15)
                    .frame(maxWidth: 58)
            } minimal: {
                Image(systemName: "figure.flexibility")
                    .foregroundStyle(activityTint)
            }
        }
    }
}

/// Il riquadro della schermata di blocco.
struct PlayerActivityLockView: View {
    let state: PlayerActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(state.phaseLabel)
                    .font(.caption2.weight(.bold))
                    .kerning(1.1)
                    .foregroundStyle(activityTint)

                if state.isDeload {
                    Text("SCARICO")
                        .font(.system(size: 9, weight: .bold))
                        .kerning(0.6)
                        .foregroundStyle(activityTint)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(activityTint.opacity(0.15), in: Capsule())
                }

                Spacer(minLength: 0)

                Text(state.workoutTitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(state.title)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(state.setLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                PlayerActivityTimer(state: state, size: 30)
            }

            if !state.nextName.isEmpty {
                Text("Poi: \(state.nextName)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            HStack(spacing: 8) {
                Button(intent: TogglePauseLiveIntent()) {
                    Label(
                        state.isPaused ? "Riprendi" : "Pausa",
                        systemImage: state.isPaused ? "play.fill" : "pause.fill"
                    )
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(activityTint)

                Button(intent: SkipStepLiveIntent()) {
                    Label("Salta", systemImage: "forward.fill")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(activityTint)

                Button(intent: LongerRestLiveIntent()) {
                    Label("+15 s", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(activityTint)
            }
            .buttonBorderShape(.capsule)
        }
        .padding(14)
    }
}

/// Il tempo: conto alla rovescia, secondi che salgono o pausa.
struct PlayerActivityTimer: View {
    let state: PlayerActivityAttributes.ContentState
    let size: CGFloat

    var body: some View {
        if state.isPaused {
            Label("In pausa", systemImage: "pause.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        } else if state.countsDown {
            Text(
                timerInterval: state.phaseStart...max(state.phaseEnd, state.phaseStart.addingTimeInterval(1)),
                countsDown: true
            )
            .font(.system(size: size, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(activityTint)
            .multilineTextAlignment(.trailing)
        } else {
            Text("\(state.elapsed) s")
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(activityTint)
        }
    }
}



// MARK: - I pulsanti della Live Activity

/// I comandi che i pulsanti della Live Activity lasciano al player, che li legge
/// dal suo archivio condiviso: pausa, salta e +15 secondi. Non serve aprire l'app.
enum PlayerCommand: String {
    case togglePause
    case skipStep
    case longerRest

    static let key = "activityCommand"

    /// Scrive il comando nell'archivio condiviso con l'app.
    func post() {
        guard let defaults = UserDefaults(suiteName: widgetGroup) else { return }

        defaults.set(rawValue, forKey: PlayerCommand.key)
        defaults.set(Date().timeIntervalSince1970, forKey: "activityCommandAt")

        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct TogglePauseLiveIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Pausa o riprendi"
    static var isDiscoverable: Bool { false }
    static var openAppWhenRun: Bool { false }

    func perform() async throws -> some IntentResult {
        PlayerCommand.togglePause.post()
        return .result()
    }
}

struct SkipStepLiveIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Salta il passo"
    static var isDiscoverable: Bool { false }
    static var openAppWhenRun: Bool { false }

    func perform() async throws -> some IntentResult {
        PlayerCommand.skipStep.post()
        return .result()
    }
}

struct LongerRestLiveIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Allunga il recupero di 15 secondi"
    static var isDiscoverable: Bool { false }
    static var openAppWhenRun: Bool { false }

    func perform() async throws -> some IntentResult {
        PlayerCommand.longerRest.post()
        return .result()
    }
}
