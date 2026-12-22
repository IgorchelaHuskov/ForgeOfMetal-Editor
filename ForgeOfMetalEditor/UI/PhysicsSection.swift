//
//  PhysicsSection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 13.12.2026.
//

import SwiftUI
import Engine
import EngineCore

struct PhysicsSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        CollapsibleSection("Physics Collider", icon: "cube.transparent") {
            if currentCollider() != nil {
                shapePicker
                shapeEditor
                offsetField
                isTriggerToggle
                useTransformScaleToggle

                Button(role: .destructive) {
                    state.entityManager?.removeComponent(ColliderComponent.self, from: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Remove Collider", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            } else {
                Button {
                    let newCollider = ColliderComponent(shape: .box(halfExtents: [0.5, 0.5, 0.5]))
                    state.entityManager?.addComponent(component: newCollider, to: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Add Collider", systemImage: "plus.circle")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    // MARK: - Выбор формы

    private var shapePicker: some View {
        Picker("Shape", selection: Binding(
            get: { colliderShapeTag() },
            set: { newShapeTag in
                guard var updatedCollider = currentCollider() else { return }
                switch newShapeTag {
                case 0: updatedCollider.shape = .box(halfExtents: [0.5, 0.5, 0.5])
                case 1: updatedCollider.shape = .sphere(radius: 0.5)
                case 2: updatedCollider.shape = .capsule(radius: 0.3, halfHeight: 0.5)
                default: break
                }
                state.entityManager?.addComponent(component: updatedCollider, to: entity)
                state.notifyComponentChanged()
            }
        )) {
            Text("Box").tag(0)
            Text("Sphere").tag(1)
            Text("Capsule").tag(2)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    // MARK: - Параметры выбранной формы

    @ViewBuilder
    private var shapeEditor: some View {
        if let colliderShape = currentCollider()?.shape {
            switch colliderShape {
            case .box:
                boxExtentsField
            case .sphere:
                sphereRadiusSlider
            case .capsule:
                capsuleRadiusSlider
                capsuleHalfHeightSlider
            }
        }
    }

    private var boxExtentsField: some View {
        Vector3Field(label: "Half Extents", value: Binding(
            get: {
                if let colliderShape = currentCollider()?.shape,
                   case .box(let halfExtents) = colliderShape {
                    return halfExtents
                }
                return SIMD3<Float>(0.5, 0.5, 0.5)
            },
            set: { newHalfExtents in
                guard var updatedCollider = currentCollider() else { return }
                updatedCollider.shape = .box(halfExtents: newHalfExtents)
                state.entityManager?.addComponent(component: updatedCollider, to: entity)
                state.notifyComponentChanged()
            }
        ), minimum: 0.001)
    }

    private var sphereRadiusSlider: some View {
        SliderRow(
            label: "Radius",
            value: Binding(
                get: {
                    if let colliderShape = currentCollider()?.shape,
                       case .sphere(let radius) = colliderShape {
                        return Double(radius)
                    }
                    return 0.5
                },
                set: { newRadius in
                    guard var updatedCollider = currentCollider() else { return }
                    updatedCollider.shape = .sphere(radius: Float(newRadius))
                    state.entityManager?.addComponent(component: updatedCollider, to: entity)
                    state.notifyComponentChanged()
                }
            ),
            range: 0.05...10.0
        )
    }

    private var capsuleRadiusSlider: some View {
        SliderRow(
            label: "Radius",
            value: Binding(
                get: {
                    if let colliderShape = currentCollider()?.shape,
                       case .capsule(let radius, _) = colliderShape {
                        return Double(radius)
                    }
                    return 0.3
                },
                set: { newRadius in
                    guard var updatedCollider = currentCollider(),
                          case .capsule(_, let currentHalfHeight) = updatedCollider.shape else { return }
                    updatedCollider.shape = .capsule(radius: Float(newRadius),
                                                     halfHeight: currentHalfHeight)
                    state.entityManager?.addComponent(component: updatedCollider, to: entity)
                    state.notifyComponentChanged()
                }
            ),
            range: 0.05...5.0
        )
    }

    private var capsuleHalfHeightSlider: some View {
        SliderRow(
            label: "Half Height",
            value: Binding(
                get: {
                    if let colliderShape = currentCollider()?.shape,
                       case .capsule(_, let halfHeight) = colliderShape {
                        return Double(halfHeight)
                    }
                    return 0.5
                },
                set: { newHalfHeight in
                    guard var updatedCollider = currentCollider(),
                          case .capsule(let currentRadius, _) = updatedCollider.shape else { return }
                    updatedCollider.shape = .capsule(radius: currentRadius,
                                                     halfHeight: Float(newHalfHeight))
                    state.entityManager?.addComponent(component: updatedCollider, to: entity)
                    state.notifyComponentChanged()
                }
            ),
            range: 0.05...10.0
        )
    }

    // MARK: - Общие параметры коллайдера

    private var offsetField: some View {
        Vector3Field(label: "Offset", value: Binding(
            get: { currentCollider()?.offset ?? .zero },
            set: { newOffset in
                guard var updatedCollider = currentCollider() else { return }
                updatedCollider.offset = newOffset
                state.entityManager?.addComponent(component: updatedCollider, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var isTriggerToggle: some View {
        Toggle("Is Trigger", isOn: Binding(
            get: { currentCollider()?.isTrigger ?? false },
            set: { newIsTrigger in
                guard var updatedCollider = currentCollider() else { return }
                updatedCollider.isTrigger = newIsTrigger
                state.entityManager?.addComponent(component: updatedCollider, to: entity)
                state.notifyComponentChanged()
            }
        ))
        .font(.caption)
    }

    private var useTransformScaleToggle: some View {
        Toggle("Use Transform Scale", isOn: Binding(
            get: { currentCollider()?.useTransformScale ?? true },
            set: { newUseTransformScale in
                guard var updatedCollider = currentCollider() else { return }
                updatedCollider.useTransformScale = newUseTransformScale
                state.entityManager?.addComponent(component: updatedCollider, to: entity)
                state.notifyComponentChanged()
            }
        ))
        .font(.caption)
    }

    // MARK: - Хелперы

    private func currentCollider() -> ColliderComponent? {
        state.entityManager?.getComponent(for: entity) as ColliderComponent?
    }

    private func colliderShapeTag() -> Int {
        guard let colliderShape = currentCollider()?.shape else { return 0 }
        switch colliderShape {
        case .box:     return 0
        case .sphere:  return 1
        case .capsule: return 2
        }
    }
}
