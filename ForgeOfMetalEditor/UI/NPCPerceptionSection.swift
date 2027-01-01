//
//  NPCPerceptionSection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 28.12.2026.
//


import SwiftUI
import Engine
import EngineCore

struct NPCPerceptionSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        CollapsibleSection("NPC Perception", icon: "eye.fill") {
            if perception() != nil {
                visionRangeField
                loseRangeField
                fovField
                detectionTimeField
                eyeHeightField
                targetRadiusField
                statusRow

                Button(role: .destructive) {
                    state.entityManager?.removeComponent(NPCPerceptionComponent.self, from: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Remove Perception", systemImage: "trash").font(.caption)
                }
                .buttonStyle(.borderless)
            } else {
                Button {
                    state.entityManager?.addComponent(component: NPCPerceptionComponent(), to: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Add Perception", systemImage: "plus.circle").font(.caption)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    // MARK: - Поля ввода

    private var visionRangeField: some View {
        row("Vision Range", binding: Binding(
            get: { perception()?.visionRange ?? 10 },
            set: { newValue in
                guard var p = perception() else { return }
                p.visionRange = max(0.1, newValue)
                state.entityManager?.addComponent(component: p, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var loseRangeField: some View {
        row("Lose Range", binding: Binding(
            get: { perception()?.loseRange ?? 12 },
            set: { newValue in
                guard var p = perception() else { return }
                p.loseRange = max(0.1, newValue)
                state.entityManager?.addComponent(component: p, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var fovField: some View {
        row("FOV°", binding: Binding(
            get: { perception()?.fovDegrees ?? 180 },
            set: { newValue in
                guard var p = perception() else { return }
                p.fovDegrees = min(360, max(0, newValue))
                state.entityManager?.addComponent(component: p, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var detectionTimeField: some View {
        row("Detection Time", binding: Binding(
            get: { perception()?.detectionTime ?? 0.5 },
            set: { newValue in
                guard var p = perception() else { return }
                p.detectionTime = max(0, newValue)
                state.entityManager?.addComponent(component: p, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var eyeHeightField: some View {
        row("Eye Height", binding: Binding(
            get: { perception()?.eyeHeight ?? 1.5 },
            set: { newValue in
                guard var p = perception() else { return }
                p.eyeHeight = max(0, newValue)
                state.entityManager?.addComponent(component: p, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var targetRadiusField: some View {
        row("Target Radius", binding: Binding(
            get: { perception()?.targetRadius ?? 0.5 },
            set: { newValue in
                guard var p = perception() else { return }
                p.targetRadius = max(0, newValue)
                state.entityManager?.addComponent(component: p, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    // MARK: - Статус (read-only)

    private var statusRow: some View {
        let canSee = perception()?.canSeeTarget ?? false
        let awareness = perception()?.awareness ?? 0
        let detectionTime = perception()?.detectionTime ?? 0.5
        let progress = detectionTime > 0 ? min(1, awareness / detectionTime) : 0

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("Status")
                    .font(.caption)
                    .frame(width: 90, alignment: .leading)

                HStack(spacing: 4) {
                    Image(systemName: canSee ? "eye.fill" : "eye.slash")
                        .font(.caption)
                        .foregroundStyle(canSee ? .green : .secondary)
                    Text(canSee ? "seeing" : "not seeing")
                        .font(.caption)
                        .foregroundStyle(canSee ? .green : .secondary)
                }
            }

            HStack(spacing: 8) {
                Text("")
                    .frame(width: 90)
                ProgressView(value: progress)
                    .progressViewStyle(.linear)
                    .frame(maxWidth: 120)
                Text("\(Int(progress * 100))%")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 36, alignment: .trailing)
            }
        }
    }

    // MARK: - Хелперы

    private func row(_ label: String, binding: Binding<Float>) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption)
                .frame(width: 90, alignment: .leading)

            FloatField(value: binding, format: "%.2f")
        }
    }

    private func perception() -> NPCPerceptionComponent? {
        state.entityManager?.getComponent(for: entity) as NPCPerceptionComponent?
    }
}
