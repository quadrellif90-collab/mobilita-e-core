//
//  ExerciseDetailView.swift
//  Mobilità e Core
//

import SwiftData
import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var showEditor = false
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                mediaSection
                parameters
                instructions
                goals
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Esercizio")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if exercise.isCustom {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showEditor = true
                        } label: {
                            Label("Modifica esercizio", systemImage: "slider.horizontal.3")
                        }
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Label("Elimina esercizio", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showEditor) {
            ExerciseEditorView(exercise: exercise)
        }
        .confirmationDialog("Eliminare questo esercizio?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Elimina", role: .destructive) { deleteExercise() }
            Button("Annulla", role: .cancel) { }
        } message: {
            Text("L'esercizio sparisce dalla libreria. Le schede che lo usano restano invariate.")
        }
    }

    private var mediaSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("GIF di esecuzione")
                    .font(.headline)
                Spacer()
                if exercise.hasMedia {
                    TagChip(text: "GIF", tint: Palette.accent)
                }
            }

            ExerciseMediaView(exercise: exercise, height: 180)

            GifPickerField(gifData: gifBinding)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var gifBinding: Binding<Data?> {
        Binding(
            get: { exercise.gifData },
            set: { newValue in
                exercise.gifData = newValue
                ExerciseImageCache.clear(uid: exercise.uid)
                try? modelContext.save()
            }
        )
    }

    private func deleteExercise() {
        modelContext.delete(exercise)
        try? modelContext.save()
        dismiss()
    }

    private var header: some View {
        HStack(spacing: 14) {
            IconBadge(symbol: exercise.symbol, tint: exercise.category.tint, size: 58)
            VStack(alignment: .leading, spacing: 6) {
                Text(exercise.name)
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Text(exercise.subtitleText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if exercise.isCustom {
                    TagChip(text: "Personalizzato", tint: Palette.orange)
                }
            }
            Spacer()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var parameters: some View {
        VStack(spacing: 0) {
            row(title: "Modalità", value: exercise.mode.title, icon: exercise.mode.symbol)
            Divider().padding(.leading, 40)
            row(
                title: "Target",
                value: exercise.mode == .reps ? "\(exercise.defaultReps) ripetizioni" : "\(exercise.defaultSeconds) secondi",
                icon: "target"
            )
            Divider().padding(.leading, 40)
            row(title: "Recupero", value: "\(exercise.defaultRest) secondi", icon: "hourglass")
        }
        .padding(.horizontal, 14)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Come si esegue")
                .font(.headline)
            Text(exercise.instructions)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var goals: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("A cosa serve")
                .font(.headline)

            Text(exercise.district.title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if exercise.goals.isEmpty {
                Text("Nessun obiettivo associato.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(exercise.goals.map(\.title).joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func row(title: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.footnote)
                .foregroundStyle(Palette.accent)
                .frame(width: 24)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
        }
        .padding(.vertical, 12)
    }
}
