//
//  EditorState.swift
//  GooseForge
//
//  Created by Igorchela on 19.10.2026.
//

import Observation
import MetalKit
import Engine

@MainActor
@Observable
final class EditorState {
    var editorWorld: EditorWorld?
    
    //поля для работы с проектом игры
    var currentProject: GameProject?
    var currentSceneURL: URL?
    
    // Счётчик для принудительного обновления UI при изменении ECS-компонентов
    private(set) var componentRevision: Int = 0
    
    func notifyComponentChanged() {
        componentRevision += 1
        editorWorld?.world.rebuildLightBuffers()
    }
    
    var entityManager: EntityManager? {
        // Читаем componentRevision, чтобы SwiftUI подписался на его изменения!
        _ = componentRevision
        return editorWorld?.world.manager
    }
    
    var selectedEntity: Entity? {
        get { editorWorld?.selectedEntity }
        set { editorWorld?.selectedEntity = newValue }
    }
    
    
    var sceneEntities: [Entity] {
        _ = componentRevision
        
        guard let world = editorWorld?.world else { return [] }
        let manager = world.manager
        
        var result: [Entity] = []
        for (entity, transform) in manager.query(TransformComponent.self) {
            // 1. Пропускаем дочерние меши внутри USDZ-моделей
            if transform.parent != nil { continue }
            
            // 2. Пропускаем служебные сущности (как в SceneSaver)
            if entity == world.activeCameraID || entity == editorWorld?.gameCameraID { continue }
            if entity == world.shadowCameraID { continue }
            if entity == world.icosahedron { continue }
            
            result.append(entity)
        }
        return result.sorted()
    }
    
    func openProject() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Выберите корневую папку проекта игры (например, MyFirstGame)"
        
        if panel.runModal() == .OK, let url = panel.url {
            let project = GameProject(name: url.lastPathComponent, rootURL: url)
            try? project.ensureDirectoriesExist()
            self.currentProject = project
            
            let defaultScene = project.scenesURL.appendingPathComponent("MainLevel.json")
            let sceneToLoad = FileManager.default.fileExists(atPath: defaultScene.path) ? defaultScene : nil
            self.currentSceneURL = defaultScene
            
            // НЕ создаём новый EditorWorld, а обновляем существующий!
            editorWorld?.open(project: project, sceneURL: sceneToLoad)
            notifyComponentChanged()
        }
    }

    
}


