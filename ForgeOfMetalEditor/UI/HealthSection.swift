//
//  HealthSection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 28.12.2026.
//


import SwiftUI
import Engine
import EngineCore

struct HealthSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        CollapsibleSection("Health", icon: "heart.fill") {
            if health() != nil {
                maximumField
                invulnerabilityField
                statusRow

                Button(role: .destructive) {
                    state.entityManager?.removeComponent(HealthComponent.self, from: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Remove Health", systemImage: "trash").font(.caption)
                }
                .buttonStyle(.borderless)
            } else {
                Button {
                    state.entityManager?.addComponent(component: HealthComponent(), to: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Add Health", systemImage: "plus.circle").font(.caption)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    // MARK: - Поля ввода

    private var maximumField: some View {
        row("Maximum HP", binding: Binding(
            get: { health()?.maximum ?? 100 },
            set: { newValue in
                guard var h = health() else { return }
                h.maximum = max(1, newValue)
                // Если current > maximum — подрезаем
                if h.current > h.maximum {
                    h.current = h.maximum
                }
                state.entityManager?.addComponent(component: h, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var invulnerabilityField: some View {
        row("Invulnerability", binding: Binding(
            get: { health()?.maxInvulnerabilityTime ?? 0.3 },
            set: { newValue in
                guard var h = health() else { return }
                h.maxInvulnerabilityTime = max(0, newValue)
                state.entityManager?.addComponent(component: h, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    // MARK: - Статус (read-only)

    private var statusRow: some View {
        let current = health()?.current ?? 0
        let maximum = health()?.maximum ?? 100
        let isDead  = health()?.isDead ?? false

        return HStack(spacing: 8) {
            Text("Status")
                .font(.caption)
                .frame(width: 90, alignment: .leading)

            Text("\(String(format: "%.0f", current))/\(String(format: "%.0f", maximum)) HP")
                .font(.caption.monospacedDigit())
                .foregroundStyle(isDead ? .red : .secondary)

            if isDead {
                Text("DEAD")
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.red)
                    .clipShape(Capsule())
            }
        }
    }

    // MARK: - Общий layout строки

    private func row(_ label: String, binding: Binding<Float>) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption)
                .frame(width: 90, alignment: .leading)

            FloatField(value: binding, format: "%.2f")
        }
    }

    // MARK: - Хелпер

    private func health() -> HealthComponent? {
        state.entityManager?.getComponent(for: entity) as HealthComponent?
    }
}
