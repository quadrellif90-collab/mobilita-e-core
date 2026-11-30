//
//  FreeSessionSettingsView.swift
//  Mobilità e Core
//

import SwiftUI

/// Serie, ripetizioni o durata e recupero per gli esercizi scelti al volo.
struct FreeSessionSettingsView: View {
    @Binding var blocks: [BlockPlan]
    @Environment(\.dismiss) private var dismiss

    @State private var editing: BlockPlan?

    var body: some View {
        NavigationStack {
            Form {
                if blocks.isEmpty {
                    Section {
                        Text("Nessun esercizio selezionato.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section {
                        ForEach(blocks) { block in
                            Button {
                                editing = block
                            } label: {
                                HStack(spacing: 12) {
                                    IconBadge(symbol: block.symbol, tint: block.phase.color, size: 36)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(block.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(block.detailText)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    } footer: {
                        Text("Tocca un esercizio per cambiare serie, ripetizioni o durata e recupero.")
                    }
                }
            }
            .navigationTitle("Modifica serie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fatto") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .sheet(item: $editing, onDismiss: { editing = nil }) { block in
                BlockSettingsView(
                    block: block,
                    onSave: { updated in
                        if let index = blocks.firstIndex(where: { $0.id == updated.id }) {
                            blocks[index] = updated
                        }
                    },
                    onDelete: {
                        blocks.removeAll { $0.id == block.id }
                    }
                )
            }
        }
    }
}
