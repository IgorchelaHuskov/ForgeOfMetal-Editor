//
//  RigidBodySection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 13.12.2026.
//

import SwiftUI
import Engine
import EngineCore

struct RigidBodySection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        CollapsibleSection("Rigid Body", icon: "circle.dotted.circle") {
            if rigidBody() != nil {
                bodyEditor

                Button(role: .destructive) {
                    state.entityManager?.removeComponent(RigidBodyComponent.self, from: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Remove Rigid Body", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            } else {
                Button {
                    let newRigidBody = RigidBodyComponent(bodyType: .dynamic)
                    state.entityManager?.addComponent(component: newRigidBody, to: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Add Rigid Body", systemImage: "plus.circle")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    @ViewBuilder
    private var bodyEditor: some View {
        if let rigidBodyComponent = rigidBody() {
            Picker("Type", selection: Binding(
                get: { rigidBody()?.bodyType ?? .dynamic },
                set: { newBodyType in
                    guard var updatedRigidBody = rigidBody() else { return }
                    updatedRigidBody.bodyType = newBodyType
                    state.entityManager?.addComponent(component: updatedRigidBody, to: entity)
                    state.notifyComponentChanged()
                }
            )) {
                Text("Static").tag(BodyType.static)
                Text("Dynamic").tag(BodyType.dynamic)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            if rigidBodyComponent.bodyType == .dynamic {
                SliderRow(
                    label: "Mass",
                    value: Binding(
                        get: { Double(rigidBody()?.mass ?? 1) },
                        set: { newMass in
                            guard var updatedRigidBody = rigidBody() else { return }
                            updatedRigidBody.mass = Float(newMass)
                            state.entityManager?.addComponent(component: updatedRigidBody, to: entity)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0.1...10_000
                )

                SliderRow(
                    label: "Bounciness",
                    value: Binding(
                        get: { Double(rigidBody()?.bounciness ?? 0) },
                        set: { newBounciness in
                            guard var updatedRigidBody = rigidBody() else { return }
                            updatedRigidBody.bounciness = Float(newBounciness)
                            state.entityManager?.addComponent(component: updatedRigidBody, to: entity)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0...1
                )

                // ▼ будущие поля: Friction, Linear Damping, Angular Damping, Freeze Rotation…
            }
        }
    }

    private func rigidBody() -> RigidBodyComponent? {
        state.entityManager?.getComponent(for: entity) as RigidBodyComponent?
    }
}
