//
//  PatrolPointSection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 22.12.2026.
//

import SwiftUI
import Engine
import EngineCore

struct PatrolPointSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        CollapsibleSection("Patrol Point", icon: "mappin.and.ellipse") {
            if patrolPoint() != nil {
                HStack(spacing: 8) {
                    Text("Order").font(.caption).frame(width: 80, alignment: .leading)
                    TextField("", value: Binding(
                        get: { patrolPoint()?.order ?? 0 },
                        set: { newOrder in
                            guard var updated = patrolPoint() else { return }
                            updated.order = newOrder
                            state.entityManager?.addComponent(component: updated, to: entity)
                            state.notifyComponentChanged()
                        }
                    ), format: .number)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
                }

                HStack(spacing: 8) {
                    Text("Route ID").font(.caption).frame(width: 80, alignment: .leading)
                    TextField("default", text: Binding(
                        get: { patrolPoint()?.routeID ?? "default" },
                        set: { newID in
                            guard var updated = patrolPoint() else { return }
                            updated.routeID = newID
                            state.entityManager?.addComponent(component: updated, to: entity)
                            state.notifyComponentChanged()
                        }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
                }

                Button(role: .destructive) {
                    state.entityManager?.removeComponent(PatrolPointComponent.self, from: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Remove Patrol Point", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            } else {
                Button {
                    state.entityManager?.addComponent(
                        component: PatrolPointComponent(order: 0, routeID: "default"),
                        to: entity
                    )
                    state.notifyComponentChanged()
                } label: {
                    Label("Mark as Patrol Point", systemImage: "plus.circle")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    private func patrolPoint() -> PatrolPointComponent? {
        state.entityManager?.getComponent(for: entity) as PatrolPointComponent?
    }
}
