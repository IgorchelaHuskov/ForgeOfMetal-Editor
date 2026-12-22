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
                    let nameComponent = state.entityManager?
                        .getComponent(for: entity) as NameComponent?
                    return nameComponent?.name ?? "Entity_\(entity)"
                },
                set: { newName in
                    state.entityManager?.addComponent(
                        component: NameComponent(newName), to: entity)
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
           (manager.getComponent(for: entity) as TransformComponent?) != nil {

            CollapsibleSection("Transform", icon: "move.3d") {
                VStack(alignment: .leading, spacing: 8) {
                    Vector3Field(label: "Position", value: Binding(
                        get: { transform()?.position ?? .zero },
                        set: { newPosition in
                            guard var updatedTransform = transform() else { return }
                            updatedTransform.position = newPosition
                            manager.addComponent(component: updatedTransform, to: entity)
                            state.notifyComponentChanged()
                        }
                    ))

                    Vector3Field(label: "Rotation", value: Binding(
                        get: {
                            guard let transform = transform() else { return .zero }
                            return eulerYXZ(from: transform.rotationQuat)
                        },
                        set: { newRotation in
                            guard var updatedTransform = transform() else { return }
                            updatedTransform.rotationQuat = quatFromEulerYXZ(newRotation)
                            manager.addComponent(component: updatedTransform, to: entity)
                            state.notifyComponentChanged()
                        }
                    ))

                    Vector3Field(label: "Scale", value: Binding(
                        get: { transform()?.scaleVec ?? .one },
                        set: { newScale in
                            guard var updatedTransform = transform() else { return }
                            updatedTransform.scaleVec = SIMD3(
                                max(0.001, newScale.x),
                                max(0.001, newScale.y),
                                max(0.001, newScale.z)
                            )
                            manager.addComponent(component: updatedTransform, to: entity)
                            state.notifyComponentChanged()
                        }
                    ))
                }
                .id(entity)   // сбрасываем поля при смене сущности
            }
        }
    }

    private func transform() -> TransformComponent? {
        state.entityManager?.getComponent(for: entity) as TransformComponent?
    }
}

// MARK: - Light

struct LightSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        if let lightComponent = light() {
            CollapsibleSection("Light", icon: "lightbulb") {
                SliderRow(
                    label: "Intensity",
                    value: Binding(
                        get: { Double(light()?.light.intensity ?? 0) },
                        set: { newIntensity in
                            guard var updatedLight = light() else { return }
                            updatedLight.light.intensity = Float(newIntensity)
                            state.entityManager?.addComponent(component: updatedLight, to: entity)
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
                            let color = light()?.light.color ?? SIMD3<Float>(1, 1, 1)
                            return Color(.sRGB,
                                         red: Double(color.x),
                                         green: Double(color.y),
                                         blue: Double(color.z))
                        },
                        set: { newColor in
                            guard var updatedLight = light() else { return }
                            let nsColor = NSColor(newColor).usingColorSpace(.sRGB) ?? .white
                            updatedLight.light.color = [
                                Float(nsColor.redComponent),
                                Float(nsColor.greenComponent),
                                Float(nsColor.blueComponent)
                            ]
                            state.entityManager?.addComponent(component: updatedLight, to: entity)
                            state.notifyComponentChanged()
                        }
                    ))
                    .labelsHidden()
                    Spacer()
                }

                if lightComponent.light.type == Sun {
                    Toggle("Casts Shadows", isOn: Binding(
                        get: { light()?.castsShadows ?? false },
                        set: { castsShadows in
                            guard var updatedLight = light() else { return }
                            updatedLight.castsShadows = castsShadows
                            state.entityManager?.addComponent(component: updatedLight, to: entity)
                            state.editorWorld?.world.setCastsShadows(castsShadows, for: entity)
                            state.notifyComponentChanged()
                        }
                    ))
                    .font(.caption)
                }

                // ▼ Здесь потом добавляйте новые настройки света (тени, radius, и т.д.)
            }
        }
    }

    private func light() -> LightComponent? {
        state.entityManager?.getComponent(for: entity) as LightComponent?
    }
}

// MARK: - Material

struct MaterialSection: View {
    let entity: Entity
    let state: EditorState
    
    var body: some View {
        if let materialTarget = findMaterialTarget() {
            CollapsibleSection("Material", icon: "circle.hexagongrid") {
                SliderRow(
                    label: "Roughness",
                    value: Binding(
                        get: { Double(material(for: materialTarget)?.material.roughness ?? 0) },
                        set: { newRoughness in
                            guard var updatedMaterial = material(for: materialTarget) else { return }
                            updatedMaterial.material.roughness = Float(newRoughness)
                            state.entityManager?.addComponent(component: updatedMaterial, to: materialTarget)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0...1
                )
                
                SliderRow(
                    label: "Metallic",
                    value: Binding(
                        get: { Double(material(for: materialTarget)?.material.metallic ?? 0) },
                        set: { newMetallic in
                            guard var updatedMaterial = material(for: materialTarget) else { return }
                            updatedMaterial.material.metallic = Float(newMetallic)
                            state.entityManager?.addComponent(component: updatedMaterial, to: materialTarget)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0...1
                )
                
                Divider().padding(.vertical, 2)
                
                textureRow("Base Color", BaseColor,
                           name: material(for: materialTarget)?.baseColorTextureName,
                           hasTexture: material(for: materialTarget)?.textures.baseColor != nil,
                           target: materialTarget)
                
                textureRow("Normal", NormalTexture,
                           name: material(for: materialTarget)?.normalTextureName,
                           hasTexture: material(for: materialTarget)?.textures.normal != nil,
                           target: materialTarget)
                
                textureRow("Roughness", RoughnessTexture,
                           name: material(for: materialTarget)?.roughnessTextureName,
                           hasTexture: material(for: materialTarget)?.textures.roughness != nil,
                           target: materialTarget)
                
                textureRow("AO", AOTexture,
                           name: material(for: materialTarget)?.aoTextureName,
                           hasTexture: material(for: materialTarget)?.textures.ambientOcclusion != nil,
                           target: materialTarget)
                
                textureRow("Metallic", MetallicTexture,
                           name: material(for: materialTarget)?.metalicTextreName,
                           hasTexture: material(for: materialTarget)?.textures.metallic != nil,
                           target: materialTarget)
                
                textureRow("Opacity", OpacityTexture,
                           name: material(for: materialTarget)?.opacityTextureName,
                           hasTexture: material(for: materialTarget)?.textures.opacity != nil,
                           target: materialTarget)
                
                tilingSection(entity: materialTarget)
            }
        }
    }
    
    /// Материал может быть на самой сущности или на её первом ребёнке (USDZ-иерархия).
    /// Возвращает сущность, на которой реально лежит MaterialComponent.
    private func findMaterialTarget() -> Entity? {
        if (state.entityManager?.getComponent(for: entity) as MaterialComponent?) != nil {
            return entity
        }
        for child in state.entityManager?.children(of: entity) ?? [] {
            if (state.entityManager?.getComponent(for: child) as MaterialComponent?) != nil {
                return child
            }
        }
        return nil
    }
    
    private func material(for target: Entity) -> MaterialComponent? {
        state.entityManager?.getComponent(for: target) as MaterialComponent?
    }
    
    private func textureRow(_ title: String,
                            _ type: TextureIndices,
                            name: String?,
                            hasTexture: Bool,
                            target: Entity) -> some View {
        TextureRow(
            title: title,
            currentName: name,
            hasTexture: hasTexture,
            onChoose: {
                if let texturePath = state.pickAsset(
                    in: state.currentProject?.texturesURL,
                    allowedExtensions: ["png", "jpg", "jpeg"],
                    title: "Выберите текстуру для \(title)"
                ) {
                    state.editorWorld?.applyTexture(name: texturePath, type: type)
                    state.notifyComponentChanged()
                }
            },
            onClear: {
                state.editorWorld?.applyTexture(name: "", type: type)
                state.notifyComponentChanged()
            }
        )
    }
    
    private func tilingSection(entity: Entity) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Texture Tiling").font(.caption).bold()
            HStack(spacing: 6) {
                TextField("", value: Binding(
                    get: {
                        let material = state.entityManager?.getComponent(for: entity) as MaterialComponent?
                        return Int(material?.tiling ?? 1)
                    },
                    set: { newValue in
                        if var material = state.entityManager?.getComponent(for: entity) as MaterialComponent? {
                            material.tiling = UInt32(max(1, newValue))
                            state.entityManager?.addComponent(component: material, to: entity)
                        }
                    }
                ), format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 60)
            }
        }
        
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
                        if let hdrPath = state.pickAsset(
                            in: state.currentProject?.texturesURL,
                            allowedExtensions: ["hdr", "exr", "ktx", "png"],
                            title: "Выберите HDR панораму"
                        ) {
                            scene.world.setSkybox(skyTextureName: hdrPath, diffuseTextureName: "")
                            state.notifyComponentChanged()
                        }
                    }
                    .controlSize(.small)

                    if let currentSkybox = scene.world.skyboxTextureName, !currentSkybox.isEmpty {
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
                        set: { newExposure in
                            scene.world.exposure = Float(newExposure)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0.1...3.0)

                SliderRow(label: "Contrast",
                    value: Binding(
                        get: { Double(scene.world.contrast) },
                        set: { newContrast in
                            scene.world.contrast = Float(newContrast)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0.5...2.0)

                SliderRow(label: "Saturation",
                    value: Binding(
                        get: { Double(scene.world.saturation) },
                        set: { newSaturation in
                            scene.world.saturation = Float(newSaturation)
                            state.notifyComponentChanged()
                        }
                    ),
                    range: 0.0...5.0)

                HStack(spacing: 8) {
                    Text("Color Tint")
                        .font(.caption)
                        .frame(width: 90, alignment: .leading)

                    ColorPicker("", selection: Binding(
                        get: {
                            let tint = scene.world.colorTint
                            return Color(.sRGB,
                                         red: Double(tint.x),
                                         green: Double(tint.y),
                                         blue: Double(tint.z))
                        },
                        set: { newTint in
                            let nsColor = NSColor(newTint).usingColorSpace(.sRGB) ?? .white
                            scene.world.colorTint = [
                                Float(nsColor.redComponent),
                                Float(nsColor.greenComponent),
                                Float(nsColor.blueComponent)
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
