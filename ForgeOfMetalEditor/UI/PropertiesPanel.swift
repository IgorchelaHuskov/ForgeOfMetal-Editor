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
                    
                    VStack(alignment: .leading, spacing: 8) {
                        // 1. Base Color
                        HStack {
                            Text("Base Color:")
                            Spacer()
                            Button("Choose...") {
                                if let texPath = state.pickAsset(
                                    in: state.currentProject?.texturesURL,
                                    allowedExtensions: ["png", "jpg", "jpeg"],
                                    title: "Выберите текстуру базового цвета"
                                ) {
                                    scene.applyTexture(name: texPath, type: BaseColor)
                                    state.notifyComponentChanged()
                                }
                            }
                            Button("✕") {
                                scene.applyTexture(name: "", type: BaseColor)
                                state.notifyComponentChanged()
                            }
                        }
                        
                        // 2. Normal Map
                        HStack {
                            Text("Normal Map:")
                            Spacer()
                            Button("Choose...") {
                                if let texPath = state.pickAsset(
                                    in: state.currentProject?.texturesURL,
                                    allowedExtensions: ["png", "jpg", "jpeg"],
                                    title: "Выберите карту нормалей"
                                ) {
                                    scene.applyTexture(name: texPath, type: NormalTexture)
                                    state.notifyComponentChanged()
                                }
                            }
                            Button("✕") {
                                scene.applyTexture(name: "", type: NormalTexture)
                                state.notifyComponentChanged()
                            }
                        }
                        
                        // 3. Roughness
                        HStack {
                            Text("Roughness:")
                            Spacer()
                            Button("Choose...") {
                                if let texPath = state.pickAsset(
                                    in: state.currentProject?.texturesURL,
                                    allowedExtensions: ["png", "jpg", "jpeg"],
                                    title: "Выберите текстуру шероховатости"
                                ) {
                                    scene.applyTexture(name: texPath, type: RoughnessTexture)
                                    state.notifyComponentChanged()
                                }
                            }
                            Button("✕") {
                                scene.applyTexture(name: "", type: RoughnessTexture)
                                state.notifyComponentChanged()
                            }
                        }
                        
                        // 4. AO
                        HStack {
                            Text("AO:")
                            Spacer()
                            Button("Choose...") {
                                if let texPath = state.pickAsset(
                                    in: state.currentProject?.texturesURL,
                                    allowedExtensions: ["png", "jpg", "jpeg"],
                                    title: "Выберите текстуру затенения (AO)"
                                ) {
                                    scene.applyTexture(name: texPath, type: AOTexture)
                                    state.notifyComponentChanged()
                                }
                            }
                            Button("✕") {
                                scene.applyTexture(name: "", type: AOTexture)
                                state.notifyComponentChanged()
                            }
                        }
                        
                        // 5. Metallic
                        HStack {
                            Text("Metallic:")
                            Spacer()
                            Button("Choose...") {
                                if let texPath = state.pickAsset(
                                    in: state.currentProject?.texturesURL,
                                    allowedExtensions: ["png", "jpg", "jpeg"],
                                    title: "Выберите текстуру металличности"
                                ) {
                                    scene.applyTexture(name: texPath, type: MetallicTexture)
                                    state.notifyComponentChanged()
                                }
                            }
                            Button("✕") {
                                scene.applyTexture(name: "", type: MetallicTexture)
                                state.notifyComponentChanged()
                            }
                        }
                        
                        // 6. Opacity
                        HStack {
                            Text("Opacity:")
                            Spacer()
                            Button("Choose...") {
                                if let texPath = state.pickAsset(
                                    in: state.currentProject?.texturesURL,
                                    allowedExtensions: ["png", "jpg", "jpeg"],
                                    title: "Выберите текстуру прозрачности"
                                ) {
                                    scene.applyTexture(name: texPath, type: OpacityTexture)
                                    state.notifyComponentChanged()
                                }
                            }
                            Button("✕") {
                                scene.applyTexture(name: "", type: OpacityTexture)
                                state.notifyComponentChanged()
                            }
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    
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
