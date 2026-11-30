//
//  SessionDetailView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct SessionDetailView: View {
    let session: WorkoutSession

    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                stats
                entriesCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Sessione")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBadge(symbol: session.goal.symbol, tint: session.goal.tint, size: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text(session.goal.title.uppercased())
                        .font(.caption2.weight(.bold))
                        .kerning(0.8)
                        .foregroundStyle(session.goal.tint)
                    Text(session.workoutTitle)
                        .font(.title3.bold())
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }

            Text(session.startedAt.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                TagChip(text: session.durationSeconds.clockString, tint: session.goal.tint)
                TagChip(text: "\(session.completedSets) serie", tint: session.goal.tint)
                TagChip(text: "\(session.completedReps) rip", tint: session.goal.tint)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var stats: some View {
        HStack(spacing: 10) {
            StatTile(value: session.durationSeconds.clockString, label: "durata")
            StatTile(value: "\(session.completedSets)", label: "serie")
            StatTile(value: "\(session.completedReps)", label: "ripetizioni")
        }
    }

    private var entriesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Esercizi")
                    .font(.headline)
                Spacer()
                if session.skippedSteps > 0 {
                    Text("\(session.skippedSteps) passaggi saltati")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if session.entries.isEmpty {
                Text("In questa sessione non è stata completata nessuna serie.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(session.entries.enumerated()), id: \.element.id) { index, entry in
                        entryRow(entry)
                        if index < session.entries.count - 1 {
                            Divider()
                                .padding(.leading, 58)
                        }
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func entryRow(_ entry: ExerciseLog) -> some View {
        HStack(spacing: 12) {
            if let exercise = exercises.first(where: { $0.uid == entry.exerciseID }) {
                IconBadge(symbol: entry.symbol, tint: exercise.category.tint, size: 40)
            } else {
                IconBadge(symbol: entry.symbol, tint: Palette.accent, size: 40)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.name)
                    .font(.subheadline.weight(.semibold))
                Text(entry.detailText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !entry.equipmentSummary.isEmpty {
                    Text("Attrezzi: \(entry.equipmentSummary)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if let weight = entry.weightText {
                    Text("Peso migliore: \(weight)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
        .padding(.vertical, 10)
    }
}
