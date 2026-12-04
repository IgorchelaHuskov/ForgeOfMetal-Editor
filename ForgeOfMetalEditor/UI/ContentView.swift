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
                if let scene = editor.editorWorld {
                    Menu("Add Model from Bundle") {
                        ForEach(scene.availableModels(), id: \.self) { modelName in
                            Button(modelName) {
                                // Вызываем метод, который мы написали ранее
                                scene.addModel(named: modelName)
                            }
                        }
                    }
                    .menuStyle(.borderlessButton)
                    .frame(maxWidth: 400)
                }
                
                
                
                Divider()
                Button("Save Scene") {
                    guard let editorWorld = editor.editorWorld else { return }
                    
                    // Сохраняем в папку Документы (или в папку открытого проекта)
                    let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
                    let saveURL = paths[0].appendingPathComponent("saved_scene.json")
                    
                    do {
                        // Передаем чистый world и игровую камеру (чтобы не перезаписать её камерой редактора)
                        try SceneSaver.save(scene: editorWorld.world,
                                            manager: editorWorld.world.manager,
                                            cameraID: editorWorld.gameCameraID,
                                            to: saveURL)
                        print("Сцена сохранена по пути: \(saveURL.path)")
                    } catch {
                        print("Ошибка сохранения: \(error)")
                    }
                }
                
            }
            .frame(width: 450) // Чуть увеличили ширину для читаемости
        }
        .padding() // Внешний отступ от краев окна
    }
}


