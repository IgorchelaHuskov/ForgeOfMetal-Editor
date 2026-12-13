//
//  InspectorSections.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 13.12.2026.
//

import SwiftUI
import Engine
import EngineCore

// MARK: - Name

struct NameSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        CollapsibleSection("Name", icon: "tag") {
            TextField("Entity Name", text: Binding(
                get: {
                    (state.entityManager?.getComponent(for: entity) as NameComponent?)?
                        .name ?? "Entity_\(entity)"
                },
                set: { name in
                    state.entityManager?.addComponent(
                        component: NameComponent(name), to: entity)
                    state.notifyComponentChanged()
                }
            ))
            .textFieldStyle(.roundedBorder)
        }
    }
}

// MARK: - Transform

struct TransformSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        if let manager = state.entityManager,
           let t = manager.getComponent(for: entity) as TransformComponent? {

            CollapsibleSection("Transform", icon: "move.3d") {
                VStack(alignment: .leading, spacing: 8) {
                    Vector3Field(label: "Position", value: Binding(
                        get: { t.position },
                        set: { new in
                            var tt = t; tt.position = new
                            manager.addComponent(component: tt, to: entity)
                        }
                    ))
                    Vector3Field(label: "Rotation", value: Binding(
                        get: { eulerYXZ(from: t.rotationQuat) },
                        set: { new in
                            var tt = t; tt.rotationQuat = quatFromEulerYXZ(new)
                            manager.addComponent(component: tt, to: entity)
                        }
                    ))
                    Vector3Field(label: "Scale", value: Binding(
                        get: { t.scaleVec },
                        set: { new in
                            var tt = t
                            tt.scaleVec = SIMD3(
                                max(0.001, new.x),
                                max(0.001, new.y),
                                max(0.001, new.z)
                            )
                            manager.addComponent(component: tt, to: entity)
                        }
                    ))
                }
                .id(entity)   // ← сбрасываем поля при смене сущности
            }
        }
    }
}

// MARK: - Light

struct LightSection: View {
    let entity: Entity
    let state: EditorState
    let lightComp: LightComponent

    var body: some View {
        CollapsibleSection("Light", icon: "lightbulb") {
            SliderRow(
                label: "Intensity",
                value: Binding(
                    get: { Double(lightComp.light.intensity) },
                    set: { v in
                        var c = lightComp; c.light.intensity = Float(v)
                        state.entityManager?.addComponent(component: c, to: entity)
                        state.notifyComponentChanged()
                    }
                ),
                range: 0...10
            )

            HStack(spacing: 8) {
                Text("Color")
                    .font(.caption)
                    .frame(width: 90, alignment: .leading)
                ColorPicker("", selection: Binding(
                    get: {
                        Color(.sRGB,
                              red: Double(lightComp.light.color.x),
                              green: Double(lightComp.light.color.y),
                              blue: Double(lightComp.light.color.z))
                    },
                    set: { newColor in
                        let ns = NSColor(newColor).usingColorSpace(.sRGB) ?? .white
                        var c = lightComp
                        c.light.color = [
                            Float(ns.redComponent),
                            Float(ns.greenComponent),
                            Float(ns.blueComponent)
                        ]
                        state.entityManager?.addComponent(component: c, to: entity)
                        state.notifyComponentChanged()
                    }
                ))
                .labelsHidden()
                Spacer()
            }

            if lightComp.light.type == Sun {
                Toggle("Casts Shadows", isOn: Binding(
                    get: { lightComp.castsShadows },
                    set: { v in
                        var c = lightComp; c.castsShadows = v
                        state.entityManager?.addComponent(component: c, to: entity)
                        state.editorWorld?.world.setCastsShadows(v, for: entity)
                        state.notifyComponentChanged()
                    }
                ))
                .font(.caption)
            }

            // ▼ Здесь потом добавляйте новые настройки света (тени, radius, и т.д.)
        }
    }
}

// MARK: - Material

struct MaterialSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        if let (target, mat) = findMaterial() {
            CollapsibleSection("Material", icon: "circle.hexagongrid") {
                SliderRow(
                    label: "Roughness",
                    value: Binding(
                        get: { Double(mat.material.roughness) },
                        set: { v in
                            var c = mat; c.material.roughness = Float(v)
                            state.entityManager?.addComponent(component: c, to: target)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0...1
                )
                SliderRow(
                    label: "Metallic",
                    value: Binding(
                        get: { Double(mat.material.metallic) },
                        set: { v in
                            var c = mat; c.material.metallic = Float(v)
                            state.entityManager?.addComponent(component: c, to: target)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0...1
                )

                Divider().padding(.vertical, 2)

                texture("Base Color", BaseColor,
                        mat.baseColorTextureName, mat.textures.baseColor != nil, target)
                texture("Normal", NormalTexture,
                        mat.normalTextureName, mat.textures.normal != nil, target)
                texture("Roughness", RoughnessTexture,
                        mat.roughnessTextureName, mat.textures.roughness != nil, target)
                texture("AO", AOTexture,
                        mat.aoTextureName, mat.textures.ambientOcclusion != nil, target)
                texture("Metallic", MetallicTexture,
                        mat.metalicTextreName, mat.textures.metallic != nil, target)
                texture("Opacity", OpacityTexture,
                        mat.opacityTextureName, mat.textures.opacity != nil, target)
            }
        }
    }

    private func findMaterial() -> (Entity, MaterialComponent)? {
        if let m = state.entityManager?.getComponent(for: entity) as MaterialComponent? {
            return (entity, m)
        }
        for child in state.entityManager?.children(of: entity) ?? [] {
            if let m = state.entityManager?.getComponent(for: child) as MaterialComponent? {
                return (child, m)
            }
        }
        return nil
    }

    private func texture(_ title: String, _ type: TextureIndices,
                         _ name: String?, _ has: Bool, _ target: Entity) -> some View {
        TextureRow(
            title: title,
            currentName: name,
            hasTexture: has,
            onChoose: {
                if let path = state.pickAsset(
                    in: state.currentProject?.texturesURL,
                    allowedExtensions: ["png", "jpg", "jpeg"],
                    title: "Выберите текстуру для \(title)"
                ) {
                    state.editorWorld?.applyTexture(name: path, type: type)
                    state.notifyComponentChanged()
                }
            },
            onClear: {
                state.editorWorld?.applyTexture(name: "", type: type)
                state.notifyComponentChanged()
            }
        )
    }
}

// MARK: - Scene Environment (когда ничего не выбрано)

struct SceneEnvironmentSection: View {
    let state: EditorState

    var body: some View {
        if let scene = state.editorWorld {

            CollapsibleSection("Scene Environment", icon: "globe") {
                HStack(spacing: 8) {
                    Text("Skybox HDR")
                        .font(.caption)
                        .frame(width: 90, alignment: .leading)
                    Button(scene.world.skyboxTextureName ?? "Choose…") {
                        if let path = state.pickAsset(
                            in: state.currentProject?.texturesURL,
                            allowedExtensions: ["hdr", "exr", "ktx", "png"],
                            title: "Выберите HDR панораму"
                        ) {
                            scene.world.setSkybox(skyTextureName: path, diffuseTextureName: "")
                            state.notifyComponentChanged()
                        }
                    }
                    .controlSize(.small)

                    if let name = scene.world.skyboxTextureName, !name.isEmpty {
                        Button {
                            scene.world.setSkybox(skyTextureName: "", diffuseTextureName: "")
                            state.notifyComponentChanged()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(.borderless)
                    }
                    Spacer()
                }
            }

            CollapsibleSection("Post-Processing", icon: "camera.filters") {
                SliderRow(label: "Exposure",
                    value: Binding(
                        get: { Double(scene.world.exposure) },
                        set: { scene.world.exposure = Float($0); state.notifyComponentChanged() }
                    ),
                    range: 0.1...3.0)

                SliderRow(label: "Contrast",
                    value: Binding(
                        get: { Double(scene.world.contrast) },
                        set: { scene.world.contrast = Float($0); state.notifyComponentChanged() }
                    ),
                    range: 0.5...2.0)

                SliderRow(label: "Saturation",
                    value: Binding(
                        get: { Double(scene.world.saturation) },
                        set: { scene.world.saturation = Float($0); state.notifyComponentChanged() }
                    ),
                    range: 0.0...5.0)

                HStack(spacing: 8) {
                    Text("Color Tint")
                        .font(.caption)
                        .frame(width: 90, alignment: .leading)
                    ColorPicker("", selection: Binding(
                        get: {
                            Color(.sRGB,
                                  red: Double(scene.world.colorTint.x),
                                  green: Double(scene.world.colorTint.y),
                                  blue: Double(scene.world.colorTint.z))
                        },
                        set: { newColor in
                            let ns = NSColor(newColor).usingColorSpace(.sRGB) ?? .white
                            scene.world.colorTint = [
                                Float(ns.redComponent),
                                Float(ns.greenComponent),
                                Float(ns.blueComponent)
                            ]
                            state.notifyComponentChanged()
                        }
                    ))
                    .labelsHidden()
                    Spacer()
                }
            }
        }
    }
}
