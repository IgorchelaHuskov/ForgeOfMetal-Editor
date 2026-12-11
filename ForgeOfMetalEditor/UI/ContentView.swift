//
//  ContentView.swift
//  GooseForge
//
//  Created by Igorchela on 19.10.2026.
//

import SwiftUI
import Engine
struct ContentView: View {
    @State var editor = EditorState()
    
    var body: some View {
        HStack(spacing: 16) {
            MetalView(editor: editor)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.black))
                .cornerRadius(12)
            
            Divider()
            
            // Правая панель управления с фиксированной шириной
            VStack(spacing: 20) {
                HStack {
                    Button("Open Project...") {
                        editor.openProject()
                    }
                    
                    if let project = editor.currentProject {
                        Text(project.name)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    } else {
                        Text("Проект не выбран")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                    }
                    Spacer()
                }
                
                HierarchyPanel(state: editor)
                
                Divider()
                
                ScrollView {
                    PropertiesPanel(state: editor)
                }.frame(maxHeight: .infinity)
                
                Divider()
                
                HStack {
                    Button("Add Cube") {
                        editor.editorWorld?.addPrimitive(.cube)
                        editor.notifyComponentChanged()
                    }
                    Button("Add Sphere") {
                        editor.editorWorld?.addPrimitive(.sphere)
                        editor.notifyComponentChanged()
                    }
                    Button("Add Plane") {
                        editor.editorWorld?.addPrimitive(.plane)
                        editor.notifyComponentChanged()
                    }
                    
                    Button("Add Terrain") {
                        editor.editorWorld?.addTerrain()
                        editor.notifyComponentChanged()
                    }
                }
                
                HStack {
                    Button("Add Sun") {
                        editor.editorWorld?.addSunLight()
                        editor.notifyComponentChanged()
                    }
                    Button("Add Point Light") {
                        editor.editorWorld?.addPointLight()
                        editor.notifyComponentChanged()
                    }
                }
                
                // Меню добавления USDZ моделей ---
                Button("Add Model...") {
                    if let relativePath = editor.pickAsset(
                        in: editor.currentProject?.modelsURL,
                        allowedExtensions: ["usdz", "usda", "usdc"],
                        title: "Выберите 3D-модель (из папки Models или любую другую для импорта)"
                    ) {
                        editor.editorWorld?.addModel(named: relativePath)
                        editor.notifyComponentChanged()
                    }
                }
                .disabled(editor.currentProject == nil)
                
                
                
                Divider()
                Button("Save Scene") {
                    guard let editorWorld = editor.editorWorld else { return }
                    
                    // Если проект открыт — сохраняем в MyFirstGame/Resources/Scenes/MainLevel.json,
                    // иначе падаем обратно на Documents
                    let saveURL = editor.currentSceneURL ?? FileManager.default
                        .urls(for: .documentDirectory, in: .userDomainMask)[0]
                        .appendingPathComponent("saved_scene.json")
                    
                    do {
                        try SceneSaver.save(
                            scene: editorWorld.world,
                            manager: editorWorld.world.manager,
                            cameraID: editorWorld.gameCameraID,
                            to: saveURL
                        )
                        print("✅ Сцена сохранена в проект: \(saveURL.path)")
                    } catch {
                        print("⚠️ Ошибка сохранения: \(error)")
                    }
                }
                .disabled(editor.currentProject == nil)
            }
            .frame(width: 450) // Чуть увеличили ширину для читаемости
        }
        .padding() // Внешний отступ от краев окна
    }
}


