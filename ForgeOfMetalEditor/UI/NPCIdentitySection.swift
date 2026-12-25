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

    // MARK: - Хелпер

    private func npc() -> NPCIdentityComponent? {
        state.entityManager?.getComponent(for: entity) as NPCIdentityComponent?
    }
}
