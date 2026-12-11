//
//  PropertiesPanel.swift
//  GooseForge
//
//  Created by Igorchela on 19.10.2026.
//

import SwiftUI
import Engine
import EngineCore

struct PropertiesPanel: View {
    let state: EditorState
    
    var body: some View {
        // Оборачиваем всё в ScrollView, чтобы если экран маленький — можно было прокрутить
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let scene = state.editorWorld, let selected = scene.selectedEntity {
                    
                    HStack {
                        Text("Name:")
                        TextField("Entity Name", text: Binding(
                            get: {
                                (state.entityManager?.getComponent(for: selected) as NameComponent?)?.name ?? "Entity_\(selected)"
                            },
                            set: { newName in
                                state.entityManager?.addComponent(component: NameComponent(newName), to: selected)
                                state.notifyComponentChanged()
                            }
                        ))
                        .textFieldStyle(.roundedBorder)
                    }

                    
                    // --- 1. БЛОК ТРАНСФОРМАЦИИ ---
                    Text("Transform").font(.headline)
                    positionSection(entity: selected)
                    rotationSection(entity: selected)
                    scaleSection(entity: selected)
                    tilingSection(entity: selected)
                    
                    if let lightComp = state.entityManager?.getComponent(for: selected) as LightComponent? {
                        
                        Divider()
                        Text("Light Settings").font(.headline)
                        
                        // 1. Интенсивность
                        HStack {
                            Text("Intensity:")
                            Slider(value: Binding(
                                get: { lightComp.light.intensity },
                                set: { newValue in
                                    var comp = lightComp
                                    comp.light.intensity = Float(newValue)
                                    state.entityManager?.addComponent(component: comp, to: selected)
                                    
                                    // ВАЖНО: Пересобираем буфер при изменении!
                                    state.notifyComponentChanged()
                                }
                            ), in: 0...10)
                            Text("\(lightComp.light.intensity, specifier: "%.2f")")
                        }
                        
                        // 2. Цвет света
                        HStack {
                            Text("Color:")
                            ColorPicker("", selection: Binding(
                                get: {
                                    Color(.sRGB,
                                          red: Double(lightComp.light.color.x),
                                          green: Double(lightComp.light.color.y),
                                          blue: Double(lightComp.light.color.z),
                                          opacity: 0.0)
                                },
                                set: { newColor in
                                    // Безопасная конвертация SwiftUI Color -> SIMD3<Float>
                                    let nsColor = NSColor(newColor).usingColorSpace(.sRGB) ?? .white
                                    
                                    var comp = lightComp
                                    comp.light.color = [
                                        Float(nsColor.redComponent),
                                        Float(nsColor.greenComponent),
                                        Float(nsColor.blueComponent)
                                    ]
                                    state.entityManager?.addComponent(component: comp, to: selected)
                                    state.notifyComponentChanged()
                                }
                            ))
                        }
                        
                        // 3. Тени (галочка)
                        if lightComp.light.type == Sun {
                            Toggle("Casts Shadows", isOn: Binding(
                                get: { lightComp.castsShadows },
                                set: { newValue in
                                    var comp = lightComp
                                    comp.castsShadows = newValue
                                    state.entityManager?.addComponent(component: comp, to: selected)
                                    
                                    state.editorWorld?.world.setCastsShadows(newValue, for: selected)
                                    
                                    // И пересобираем буферы, и пинаем SwiftUI для перерисовки!
                                    state.notifyComponentChanged()
                                }
                            ))
                        }
                    }
                    
                    
                    
                    Divider().padding(.vertical, 8)
                    
                    // --- 2. БЛОК МАТЕРИАЛОВ ---
                    Text("Material").font(.headline)

                    // Выносим поиск в замыкание, чтобы не ломать ViewBuilder
                    let (materialTarget, materialComp): (Entity, MaterialComponent?) = {
                        if let mat = state.entityManager?.getComponent(for: selected) as MaterialComponent? {
                            return (selected, mat)
                        }
                        let children = state.entityManager?.children(of: selected) ?? []
                        for child in children {
                            if let childMat = state.entityManager?.getComponent(for: child) as MaterialComponent? {
                                return (child, childMat)
                            }
                        }
                        return (selected, nil)
                    }()

                    if let mat = materialComp {
                        VStack(alignment: .leading, spacing: 8) {
                            
                            // ★ ДОБАВЛЯЕМ СЛАЙДЕРЫ ДЛЯ ОТЛАДКИ СВЕТА
                            HStack {
                                Text("Roughness:")
                                Slider(value: Binding(
                                    get: { Double(mat.material.roughness) },
                                    set: { newValue in
                                        var comp = mat
                                        comp.material.roughness = Float(newValue)
                                        state.entityManager?.addComponent(component: comp, to: materialTarget)
                                        state.notifyComponentChanged()
                                    }
                                ), in: 0...1)
                                Text("\(mat.material.roughness, specifier: "%.2f")")
                            }
                            
                            HStack {
                                Text("Metallic:")
                                Slider(value: Binding(
                                    get: { Double(mat.material.metallic) },
                                    set: { newValue in
                                        var comp = mat
                                        comp.material.metallic = Float(newValue)
                                        // Исправлено: записываем в materialTarget, а не в selected
                                        state.entityManager?.addComponent(component: comp, to: materialTarget)
                                        state.notifyComponentChanged()
                                    }
                                ), in: 0...1)
                                Text("\(mat.material.metallic, specifier: "%.2f")")
                            }
                            
                            Divider().padding(.vertical, 4)

                            // 1. Base Color
                            textureRow(title: "Base Color", type: BaseColor, currentName: mat.baseColorTextureName, hasTexture: mat.textures.baseColor != nil, scene: scene)
                            
                            // 2. Normal Map
                            textureRow(title: "Normal Map", type: NormalTexture, currentName: mat.normalTextureName, hasTexture: mat.textures.normal != nil, scene: scene)
                            
                            // 3. Roughness
                            textureRow(title: "Roughness Map", type: RoughnessTexture, currentName: mat.roughnessTextureName, hasTexture: mat.textures.roughness != nil, scene: scene)
                            
                            // 4. AO
                            textureRow(title: "AO Map", type: AOTexture, currentName: mat.aoTextureName, hasTexture: mat.textures.ambientOcclusion != nil, scene: scene)
                            
                            // 5. Metallic
                            textureRow(title: "Metallic Map", type: MetallicTexture, currentName: mat.metalicTextreName, hasTexture: mat.textures.metallic != nil, scene: scene)
                            
                            // 6. Opacity
                            textureRow(title: "Opacity Map", type: OpacityTexture, currentName: mat.opacityTextureName, hasTexture: mat.textures.opacity != nil, scene: scene)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    
                } else {
                    Text("No entity selected")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Divider().padding(.vertical, 8)
                    
                    // В PropertiesPanel, блок Scene Environment:
                    Text("Scene Environment").font(.headline)
                    
                    if let scene = state.editorWorld {
                        VStack(alignment: .leading, spacing: 8) {
                            // 1. Основная текстура неба
                            HStack {
                                Text("Skybox HDR:")
                                Spacer()
                                Button(scene.world.skyboxTextureName ?? "Choose HDR...") {
                                    if let skyPath = state.pickAsset(
                                        in: state.currentProject?.texturesURL,
                                        allowedExtensions: ["hdr", "exr", "ktx", "png"],
                                        title: "Выберите HDR панораму или кубмапу неба"
                                    ) {
                                        scene.world.setSkybox(skyTextureName: skyPath, diffuseTextureName: "")
                                        state.notifyComponentChanged()
                                    }
                                }
                                if let name = scene.world.skyboxTextureName, !name.isEmpty {
                                    Button("✕") {
                                        scene.world.setSkybox(skyTextureName: "", diffuseTextureName: "")
                                        state.notifyComponentChanged()
                                    }
                                }
                            }
                        }
                        
                        Divider().padding(.vertical, 4)
                        Text("Post-Processing").font(.subheadline).bold()
                        
                        // 2. Exposure
                        HStack {
                            Text("Exposure:")
                            Slider(value: Binding(
                                get: { Double(scene.world.exposure) },
                                set: { scene.world.exposure = Float($0)
                                    state.notifyComponentChanged()}
                            ), in: 0.1...3.0)
                            Text("\(scene.world.exposure, specifier: "%.2f")")
                        }
                        
                        // 3. Contrast
                        HStack {
                            Text("Contrast:")
                            Slider(value: Binding(
                                get: { Double(scene.world.contrast) },
                                set: { scene.world.contrast = Float($0) }
                            ), in: 0.5...2.0)
                            Text("\(scene.world.contrast, specifier: "%.2f")")
                        }
                        
                        // 4. Saturation
                        HStack {
                            Text("Saturation:")
                            Slider(value: Binding(
                                get: { Double(scene.world.saturation) },
                                set: { scene.world.saturation = Float($0) }
                            ), in: 0.0...5.0)
                            Text("\(scene.world.saturation, specifier: "%.2f")")
                        }
                        // 5. Tint
                        HStack {
                            Text("Color Tint:")
                            ColorPicker("", selection: Binding(
                                get: {
                                    Color(.sRGB,
                                          red: Double(scene.world.colorTint.x),
                                          green: Double(scene.world.colorTint.y),
                                          blue: Double(scene.world.colorTint.z))
                                },
                                set: { newColor in
                                    let nsColor = NSColor(newColor).usingColorSpace(.sRGB) ?? .white
                                    scene.world.colorTint = [
                                        Float(nsColor.redComponent),
                                        Float(nsColor.greenComponent),
                                        Float(nsColor.blueComponent)
                                    ]
                                }
                            ))
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                
                Spacer() // Прижимает контент к верху
            }
            .padding()
        }
        .frame(width: 450, alignment: .leading)
        .background(.ultraThinMaterial)
    }
    
    private func positionSection(entity: Entity) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Position").font(.caption).bold()
            HStack(spacing: 6) {
                FloatInput(label: "X", entity: entity, state: state,
                           get: { $0.position.x }, set: { $0.position.x = $1 })
                FloatInput(label: "Y", entity: entity, state: state,
                           get: { $0.position.y }, set: { $0.position.y = $1 })
                FloatInput(label: "Z", entity: entity, state: state,
                           get: { $0.position.z }, set: { $0.position.z = $1 })
            }
        }
    }
    
    @ViewBuilder
    private func textureRow(title: String, type: TextureIndices, currentName: String?, hasTexture: Bool, scene: EditorWorld) -> some View {
        HStack {
            Text(title + ":").frame(width: 100, alignment: .leading)
            
            // ★ ПОКАЗЫВАЕМ ИМЯ ТЕКСТУРЫ
            if let name = currentName, !name.isEmpty {
                Text(name).lineLimit(1).foregroundStyle(.blue)
            } else if hasTexture {
                // Если текстура есть, но имени нет — значит она вшита в USDZ
                Text("Embedded (USDZ)").lineLimit(1).foregroundStyle(.secondary)
            } else {
                Text("None").foregroundStyle(.gray)
            }
            
            Spacer()
            
            Button("Choose...") {
                if let texPath = state.pickAsset(
                    in: state.currentProject?.texturesURL,
                    allowedExtensions: ["png", "jpg", "jpeg"],
                    title: "Выберите текстуру для \(title)"
                ) {
                    scene.applyTexture(name: texPath, type: type)
                    state.notifyComponentChanged()
                }
            }
            
            Button("✕") {
                scene.applyTexture(name: "", type: type)
                state.notifyComponentChanged()
            }
            .disabled(!hasTexture && currentName == nil)
        }
    }
    
    private func rotationSection(entity: Entity) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Rotation (rad)").font(.caption).bold()
            HStack(spacing: 6) {
                FloatInput(label: "X", entity: entity, state: state,
                           get: { eulerYXZ(from: $0.rotationQuat).x },
                           set: { t, v in
                    var e = eulerYXZ(from: t.rotationQuat)
                    e.x = v
                    t.rotationQuat = quatFromEulerYXZ(e)
                })
                FloatInput(label: "Y", entity: entity, state: state,
                           get: { eulerYXZ(from: $0.rotationQuat).y },
                           set: { t, v in
                    var e = eulerYXZ(from: t.rotationQuat)
                    e.y = v
                    t.rotationQuat = quatFromEulerYXZ(e)
                })
                FloatInput(label: "Z", entity: entity, state: state,
                           get: { eulerYXZ(from: $0.rotationQuat).z },
                           set: { t, v in
                    var e = eulerYXZ(from: t.rotationQuat)
                    e.z = v
                    t.rotationQuat = quatFromEulerYXZ(e)
                })
            }
        }
    }
    
    private func scaleSection(entity: Entity) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Scale").font(.caption).bold()
            HStack(spacing: 6) {
                FloatInput(label: "X", entity: entity, state: state,
                           get: { $0.scaleVec.x },
                           set: { t, v in t.scaleVec.x = max(0.001, v) })
                FloatInput(label: "Y", entity: entity, state: state,
                           get: { $0.scaleVec.y },
                           set: { t, v in t.scaleVec.y = max(0.001, v) })
                FloatInput(label: "Z", entity: entity, state: state,
                           get: { $0.scaleVec.z },
                           set: { t, v in t.scaleVec.z = max(0.001, v) })
            }
        }
    }
    
    // В PropertiesPanel.swift, внутри body, после scaleSection:
    private func tilingSection(entity: Entity) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Texture Tiling").font(.caption).bold()
            HStack(spacing: 6) {
                TextField("", value: Binding(
                    get: {
                        let mat = state.entityManager?.getComponent(for: entity) as MaterialComponent?
                        return Int(mat?.tiling ?? 1)
                    },
                    set: { newValue in
                        if var mat = state.entityManager?.getComponent(for: entity) as MaterialComponent? {
                            mat.tiling = UInt32(max(1, newValue))
                            state.entityManager?.addComponent(component: mat, to: entity)
                        }
                    }

                ), format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 60)
            }
        }
    }
}


    // MARK: - Универсальное поле

struct FloatInput: View {
    let label: String
    let entity: Entity
    let state: EditorState
    let get: (TransformComponent) -> Float
    let set: (inout TransformComponent, Float) -> Void
    
    @State private var text: String = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        HStack(spacing: 2) {
            if !label.isEmpty {
                Text(label).font(.caption2).foregroundStyle(.secondary)
            }
            TextField("", text: $text)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 55)
                .focused($isFocused)
                .onAppear { syncFromManager() }
                .onSubmit { commit() }
                .onChange(of: isFocused) { _, focused in
                    if !focused { commit() }
                }
                .onChange(of: entity) { _, _ in
                    text = ""
                    syncFromManager()
                }
        }
    }
    
    private func syncFromManager() {
        guard let manager = state.entityManager,
              let t = manager.getComponent(for: entity) as TransformComponent? else { return }
        let v = get(t)
        text = format(v)
    }
    
    private func format(_ v: Float) -> String {
        if v == v.rounded() { return String(Int(v)) }
        return String(format: "%.3f", v)
    }
    
    private func commit() {
        guard let manager = state.entityManager,
              let v = Float(text) else {
            syncFromManager()
            return
        }
        var t = manager.getComponent(for: entity) as TransformComponent? ?? TransformComponent()
        set(&t, v)
        manager.addComponent(component: t, to: entity)
    }
}
