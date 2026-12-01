//
//  WeeklyProgramView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct WeeklyProgramView: View {
    @Environment(\.dismiss) private var dismiss

    @Query private var workouts: [Workout]

    @State private var program: [Int: UUID] = [:]

    private var sortedWorkouts: [Workout] {
        workouts.sorted { first, second in
            if first.isPreset != second.isPreset { return !first.isPreset }
            let firstIndex = TrainingGoal.allCases.firstIndex(of: first.goal) ?? TrainingGoal.allCases.count
            let secondIndex = TrainingGoal.allCases.firstIndex(of: second.goal) ?? TrainingGoal.allCases.count
            if firstIndex != secondIndex { return firstIndex < secondIndex }
            return first.title.localizedCaseInsensitiveCompare(second.title) == .orderedAscending
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    daysCard
                    infoCard

                    if !program.isEmpty {
                        Button(role: .destructive) {
                            withAnimation(.snappy) {
                                program = [:]
                            }
                        } label: {
                            Text("Svuota programma")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Palette.background)
            .navigationTitle("Programma")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Annulla")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(Palette.accent.opacity(0.12), in: Capsule())
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        save()
                    } label: {
                        Text("Fatto")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Palette.accent, in: Capsule())
                    }
                }
            }
            .onAppear {
                program = WeeklyProgram.load()
            }
        }
    }

    private var daysCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(ProgramDay.allCases.enumerated()), id: \.element.id) { index, day in
                dayRow(day)

                if index < ProgramDay.allCases.count - 1 {
                    Divider()
                }
            }
        }
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func dayRow(_ day: ProgramDay) -> some View {
        let workout = program[day.rawValue].flatMap { uid in
            workouts.first { $0.uid == uid }
        }

        return Menu {
            Button("Riposo") {
                program[day.rawValue] = nil
            }

            Divider()

            ForEach(sortedWorkouts) { option in
                Button(option.title) {
                    program[day.rawValue] = option.uid
                }
            }
        } label: {
            HStack(spacing: 12) {
                Text(day.name)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Spacer(minLength: 8)

                Text(workout?.title ?? "Riposo")
                    .font(.subheadline.weight(workout == nil ? .regular : .semibold))
                    .foregroundStyle(workout == nil ? Color.secondary : Palette.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
    }

    private var infoCard: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBadge(symbol: "calendar", tint: Palette.accent, size: 44)

            Text("La scheda di oggi compare in cima a Schede con Inizia.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func save() {
        WeeklyProgram.save(program)
        dismiss()
    }
}
