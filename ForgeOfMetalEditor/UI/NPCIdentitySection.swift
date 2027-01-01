//
//  NPCIdentitySection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 23.12.2026.
//

import SwiftUI
import Engine
import EngineCore

struct NPCIdentitySection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        CollapsibleSection("NPC Identity", icon: "figure.walk") {
            if npc() != nil {
                routeIDField
                speedSlider
                chaseSpeedSlider
                waitTimeSlider
                runAnimationField
                idleAnimationField
                attackAnimationsField

                Button(role: .destructive) {
                    state.entityManager?.removeComponent(NPCIdentityComponent.self, from: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Remove NPC Identity", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            } else {
                Button {
                    let newNPC = NPCIdentityComponent()
                    state.entityManager?.addComponent(component: newNPC, to: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Make NPC", systemImage: "plus.circle")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    // MARK: - Поля

    /// TextField для routeID
    private var routeIDField: some View {
        HStack(spacing: 8) {
            Text("Route ID")
                .font(.caption)
                .frame(width: 90, alignment: .leading)

            TextField("default", text: Binding(
                get: { npc()?.routeID ?? "default" },
                set: { newValue in
                    guard var updated = npc() else { return }
                    updated.routeID = newValue
                    state.entityManager?.addComponent(component: updated, to: entity)
                    state.notifyComponentChanged()
                }
            ))
            .textFieldStyle(.roundedBorder)
            .controlSize(.small)
        }
    }

    /// Слайдер для speed (0.5...8.0)
    private var speedSlider: some View {
        SliderRow(
            label: "Speed",
            value: Binding(
                get: { Double(npc()?.speed ?? 2.0) },
                set: { newValue in
                    guard var updated = npc() else { return }
                    updated.speed = Float(newValue)
                    state.entityManager?.addComponent(component: updated, to: entity)
                    state.notifyComponentChanged()
                }
            ),
            range: 0.5...8.0
        )
    }
    
    private var chaseSpeedSlider: some View {
        SliderRow(
            label: "Pursuit Speed",
            value: Binding(
                get: { Double(npc()?.chaseSpeed ?? 2.0) },
                set: { newValue in
                    guard var updated = npc() else { return }
                    updated.chaseSpeed = Float(newValue)
                    state.entityManager?.addComponent(component: updated, to: entity)
                    state.notifyComponentChanged()
                }
            ),
            range: 0.5...8.0
        )
    }

    /// Слайдер для waitTime (0...10 сек)
    private var waitTimeSlider: some View {
        SliderRow(
            label: "Wait Time",
            value: Binding(
                get: { Double(npc()?.waitTime ?? 2.0) },
                set: { newValue in
                    guard var updated = npc() else { return }
                    updated.waitTime = Float(newValue)
                    state.entityManager?.addComponent(component: updated, to: entity)
                    state.notifyComponentChanged()
                }
            ),
            range: 0...10
        )
    }

    /// TextField для файла анимации бега (например "Running.usdz")
    private var runAnimationField: some View {
        HStack(spacing: 8) {
            Text("Run Anim")
                .font(.caption)
                .frame(width: 90, alignment: .leading)

            TextField("Running.usdz", text: Binding(
                get: { npc()?.runAnimationFile ?? "" },
                set: { newValue in
                    guard var updated = npc() else { return }
                    updated.runAnimationFile = newValue
                    state.entityManager?.addComponent(component: updated, to: entity)
                    state.notifyComponentChanged()
                }
            ))
            .textFieldStyle(.roundedBorder)
            .controlSize(.small)
        }
    }

    /// TextField для idle-анимации (пусто = использовать дефолтный клип модели)
    private var idleAnimationField: some View {
        HStack(spacing: 8) {
            Text("Idle Anim")
                .font(.caption)
                .frame(width: 90, alignment: .leading)

            TextField("(default)", text: Binding(
                get: { npc()?.idleAnimationFile ?? "" },
                set: { newValue in
                    guard var updated = npc() else { return }
                    updated.idleAnimationFile = newValue
                    state.entityManager?.addComponent(component: updated, to: entity)
                    state.notifyComponentChanged()
                }
            ))
            .textFieldStyle(.roundedBorder)
            .controlSize(.small)
        }
    }
    
    private var attackAnimationsField: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Attack Anims")
                    .font(.caption)
                    .frame(width: 90, alignment: .leading)
                Spacer()
                Button {
                    guard var updated = npc() else { return }
                    updated.attackAnimationFiles.append("Attack.usdz")
                    state.entityManager?.addComponent(component: updated, to: entity)
                    state.notifyComponentChanged()
                } label: {
                    Image(systemName: "plus.circle")
                }
                .buttonStyle(.borderless)
            }

            // id: \.element → строки не «прыгают» при удалении (если имена уникальны)
            ForEach(Array((npc()?.attackAnimationFiles ?? []).enumerated()), id: \.element) { idx, name in
                HStack(spacing: 4) {
                    TextField("Attack.usdz", text: Binding(
                        get: { npc()?.attackAnimationFiles[safe: idx] ?? "" },   // ← safe subscript
                        set: { newName in
                            guard var updated = npc() else { return }
                            guard updated.attackAnimationFiles.indices.contains(idx) else { return }  // ← защита
                            updated.attackAnimationFiles[idx] = newName
                            state.entityManager?.addComponent(component: updated, to: entity)
                            state.notifyComponentChanged()
                        }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)

                    Button {
                        guard var updated = npc() else { return }
                        guard updated.attackAnimationFiles.indices.contains(idx) else { return }  // ← защита
                        updated.attackAnimationFiles.remove(at: idx)
                        state.entityManager?.addComponent(component: updated, to: entity)
                        state.notifyComponentChanged()
                    } label: {
                        Image(systemName: "trash").font(.caption2)
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    // MARK: - Хелпер

    private func npc() -> NPCIdentityComponent? {
        state.entityManager?.getComponent(for: entity) as NPCIdentityComponent?
    }
}


extension Array {
    /// Возвращает элемент, если индекс в пределах массива, иначе nil.
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
