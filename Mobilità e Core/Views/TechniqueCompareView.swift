//
//  TechniqueCompareView.swift
//  Mobilità e Core
//
//  Il tuo video accanto alla dimostrazione, per confrontare la tecnica.
//

import SwiftData
import SwiftUI

/// Il tuo video breve accanto alla dimostrazione dell'esercizio: si guardano
/// insieme, si ricominciano insieme e restano sul telefono. Se la dimostrazione
/// manca, si può cercarla nel catalogo libero o aggiungerla dall'editor.
struct TechniqueCompareView: View {
    let exercise: Exercise

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var syncSeed = UUID()
    @State private var demo: RemoteDemo?
    @State private var searching = false
    @State private var missed = false

    private var library: DemoLibrary {
        DemoLibrary.shared
    }

    private var hasReference: Bool {
        ExerciseImageCache.image(for: exercise) != nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                pairCard
                referenceCard
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Palette.background)
        .navigationTitle("Confronta la tecnica")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Fatto") { dismiss() }
                    .fontWeight(.semibold)
            }
        }
    }

    // MARK: - I due video

    private var pairCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tu")
                        .font(.caption.weight(.bold))
                        .kerning(1.1)
                        .foregroundStyle(Palette.accent)
                    Text("il tuo video breve")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Dimostrazione")
                        .font(.caption.weight(.bold))
                        .kerning(1.1)
                        .foregroundStyle(Palette.indigo)
                    Text("dal catalogo")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(alignment: .top, spacing: 10) {
                ExerciseVideoView(exercise: exercise, height: 210, autoplay: true)
                    .id("tu-\(syncSeed.uuidString)")

                ExerciseMediaView(exercise: exercise, height: 210, showsBadge: false)
                    .id("demo-\(syncSeed.uuidString)")
            }

            Button {
                withAnimation(.snappy) {
                    syncSeed = UUID()
                }
            } label: {
                Label("Ricomincia entrambi", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .tint(Palette.accent)

            Text("Guarda prima la dimostrazione, poi il tuo video: i due partono insieme e il pulsante li ricomincia insieme.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - La dimostrazione

    @ViewBuilder
    private var referenceCard: some View {
        if hasReference {
            VStack(alignment: .leading, spacing: 8) {
                Text("La dimostrazione arriva dal catalogo libero o dalla GIF che hai aggiunto all'esercizio: resta sul telefono e non serve internet.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("La dimostrazione non c'è ancora")
                    .font(.headline)

                Text("Cercala nel catalogo libero di wger.de (prima in italiano, poi in inglese): se la trova, resta nell'esercizio e non serve internet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    searchDemo()
                } label: {
                    Label(
                        searching ? "Cerco la dimostrazione…" : "Cerca la dimostrazione",
                        systemImage: "magnifyingglass"
                    )
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .tint(Palette.accent)
                .disabled(searching)

                if missed {
                    Text("Il catalogo non ha una dimostrazione con questo nome: puoi aggiungere una GIF dal dettaglio dell'esercizio.")
                        .font(.footnote)
                        .foregroundStyle(Palette.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    /// Cerca la dimostrazione per nome e la salva nell'esercizio.
    private func searchDemo() {
        searching = true
        missed = false

        Task {
            let found = await library.find(exercise.name)
            demo = found

            guard let found, let url = found.image else {
                searching = false
                missed = true
                return
            }

            guard let (data, _) = try? await URLSession.shared.data(from: url) else {
                searching = false
                missed = true
                return
            }

            exercise.gifData = data
            ExerciseImageCache.clear(uid: exercise.uid)
            try? modelContext.save()

            searching = false
            withAnimation(.snappy) {
                syncSeed = UUID()
            }
        }
    }
}
