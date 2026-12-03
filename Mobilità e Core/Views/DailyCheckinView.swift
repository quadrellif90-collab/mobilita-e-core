//
//  DailyCheckinView.swift
//  Mobilità e Core
//
//  Le domande di ogni giorno, prima di allenarsi.
//

import SwiftUI

/// Le domande prima di ogni giornata di allenamento: come stai, il fastidio,
/// se è cambiato qualcosa, se serve il fisioterapista. Le risposte tolgono
/// serie alla scheda di oggi o la cambiano in una seduta di recupero.
struct DailyCheckinView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var checkin = DailyCheckin.load() ?? DailyCheckin()

    /// Cosa fare dopo le risposte: per esempio avviare la seduta adattata.
    var onSave: (DailyCheckin) -> Void = { _ in }

    var body: some View {
        Form {
            feelingSection
            painSection
            changeSection
            physioSection
            noteSection
            sessionSection
        }
        .navigationTitle("Come stai oggi")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: checkin.painLevel) { _, value in
            if value == 0 {
                checkin.districtRaw = ""
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Fatto") { save() }
                    .fontWeight(.semibold)
            }
        }
    }

    private func save() {
        checkin.day = Calendar.current.startOfDay(for: Date())
        checkin.createdAt = Date()
        checkin.save()
        onSave(checkin)
        dismiss()
    }

    // MARK: - Come stai

    private var feelingSection: some View {
        Section {
            FlowLayout(spacing: 8) {
                ForEach(DailyCheckin.feelings, id: \.self) { value in
                    FilterChip(
                        text: DailyCheckin.feelingTitle(value),
                        isSelected: checkin.feeling == value,
                        tint: feelingTint(value)
                    ) {
                        checkin.feeling = value
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text("Come stai")
        } footer: {
            Text("Da «scarico» a «alla grande»: una giornata scarica o stanca chiede una scheda più leggera.")
        }
    }

    private func feelingTint(_ value: Int) -> Color {
        switch value {
        case 1: return Palette.red
        case 2: return Palette.orange
        case 3: return Palette.blue
        case 4: return Palette.green
        default: return Palette.accent
        }
    }

    // MARK: - Fastidio

    private var painSection: some View {
        Section {
            Stepper(value: $checkin.painLevel, in: 0...10) {
                HStack(spacing: 8) {
                    Text("Fastidio")
                    Spacer(minLength: 8)
                    Text(checkin.painLevel == 0 ? "nessuno" : "\(checkin.painLevel) su 10")
                        .foregroundStyle(PainScale.tint(for: checkin.painLevel))
                        .monospacedDigit()
                }
            }

            Picker("Dove", selection: districtBinding) {
                Text("Nessuna zona").tag(MuscleDistrict?.none)

                ForEach(MuscleDistrict.allCases) { district in
                    Text(district.title).tag(MuscleDistrict?.some(district))
                }
            }
            .disabled(checkin.painLevel == 0)
        } header: {
            Text("Fastidio di oggi")
        } footer: {
            Text("La zona con fastidio resta fuori dal carico: sopra sette la scheda di oggi toglie due serie a ogni esercizio.")
        }
    }

    private var districtBinding: Binding<MuscleDistrict?> {
        Binding(
            get: { checkin.district },
            set: { checkin.districtRaw = $0?.rawValue ?? "" }
        )
    }

    // MARK: - Cosa è cambiato

    private var changeSection: some View {
        Section {
            FlowLayout(spacing: 8) {
                ForEach(CheckinChange.allCases) { change in
                    FilterChip(
                        text: change.title,
                        isSelected: checkin.change == change,
                        tint: changeTint(change)
                    ) {
                        checkin.changeRaw = change.rawValue
                    }
                }
            }
            .padding(.vertical, 4)

            Text(checkin.change.detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } header: {
            Text("È cambiato qualcosa?")
        } footer: {
            Text("Meglio e peggio bastano per alleggerire; un infortunio nuovo protegge la zona, una malattia chiede di recuperare invece di allenarsi.")
        }
    }

    private func changeTint(_ change: CheckinChange) -> Color {
        switch change {
        case .nessuno: return Palette.accent
        case .meglio: return Palette.green
        case .peggio: return Palette.orange
        case .infortunio: return Palette.rose
        case .malattia: return Palette.red
        }
    }

    // MARK: - Fisioterapista e nota

    private var physioSection: some View {
        Section {
            Toggle("Serve una revisione del fisioterapista", isOn: $checkin.needsPhysio)

            NavigationLink {
                ClinicalPlanView()
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Indicazioni del fisioterapista")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(ClinicalPlan.load()?.summary ?? "Nessuna indicazione")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } header: {
            Text("Fisioterapista")
        } footer: {
            Text("Con una revisione aggiorna zona, fastidio e movimenti: la settimana che generi dopo li segue, e le schede che li toccano partono già adattate.")
        }
    }

    private var noteSection: some View {
        Section {
            TextField(
                "Cosa vuoi segnare di oggi",
                text: $checkin.note,
                axis: .vertical
            )
            .lineLimit(2...5)
        } header: {
            Text("Nota")
        }
    }

    // MARK: - La scheda di oggi

    private var sessionSection: some View {
        Section {
            HStack(spacing: 10) {
                IconBadge(symbol: "figure.strengthtraining.functional", tint: sessionTint, size: 34)

                Text(checkin.adaptationText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if checkin.needsPhysio {
                Text("Prima di tornare al carico, fai vedere la zona al fisioterapista: nel frattempo la seduta resta leggera.")
                    .font(.caption)
                    .foregroundStyle(Palette.rose)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } header: {
            Text("La scheda di oggi")
        } footer: {
            Text("Le domande tornano domani, prima della prossima seduta: una volta al giorno, così la scheda segue come stai.")
        }
    }

    private var sessionTint: Color {
        if checkin.needsRest {
            return Palette.orange
        }
        return checkin.setReduction > 0 ? Palette.blue : Palette.accent
    }
}
