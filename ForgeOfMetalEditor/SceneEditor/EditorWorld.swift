//
//  EditorWorld.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 30.11.2026.
//

import Observation
import MetalKit
import Engine
import EngineCore

@Observable
class EditorWorld {
    var editorCameraID: Entity!
    var gameCameraID:   Entity?
    var selectedEntity: Entity?
    
    var project:            GameProject?
    var currentSceneURL:    URL?
    
    let world:  World
    let device: MTLDevice
    
    init(device: MTLDevice, library: MTLLibrary,  project: GameProject? = nil, sceneURL: URL? = nil) {
        self.device             = device
        self.project            = project
        self.currentSceneURL    = sceneURL
        self.world              = World(device: device, library: library)
        
        if let url = sceneURL { loadScene(from: url) }
        
        world.systems = [
            FreeFlyCameraSystem(),
            ShadowCameraSystem(),
            AnimationSystem()
        ]
        world.rebuildLightBuffers()
    }
    
    func loadScene(from url: URL) {
        do {
            try world.loadScene(from: url, baseAssetsURL: project?.resourcesURL)
            self.currentSceneURL = url
            self.gameCameraID = world.activeCameraID
            world.rebuildLightBuffers()
        } catch { print("⚠️ Scene load failed: \(error)") }
    }
    
    func open(project: GameProject, sceneURL: URL?) {
        self.project = project
        self.currentSceneURL = sceneURL ?? project.scenesURL.appendingPathComponent("MainLevel.json")
        self.selectedEntity = nil
        self.gameCameraID = nil
        
        // 1. Полностью очищаем менеджер от старых сущностей и камер
        world.manager.removeAllEntities()
        world.textureController.clearCacheTextures()
        world.textureController.baseAssetsURL = project.resourcesURL
        // 2. Если в проекте уже есть сохранённая сцена — загружаем её
        if let url = sceneURL, FileManager.default.fileExists(atPath: url.path) {
            loadScene(from: url)
        }
        // 3. Создаём заново камеру редактора, делаем её активной и обновляем буферы
        setupEditorCameras()
        world.rebuildLightBuffers()
    }


    
    func setupEditorCameras() {
        // 1. Камера Редактора (Свободный полет)
        editorCameraID = world.manager.createEntity()
        world.manager.addComponent(component: CameraComponent(), to: editorCameraID)
        world.manager.addComponent(component: FreeFlyCameraComponent(), to: editorCameraID)
        var transform = TransformComponent()
        transform.position = [48, 4, 15] // Ставим рядом с деревней!
        world.manager.addComponent(component: transform, to: editorCameraID)
        
        // По умолчанию включаем TPS камеру
        world.activeCameraID = editorCameraID
    }
    
    func duplicateSelectedEntity() {
        guard let selected = selectedEntity else { return }
        
        let newEntity = world.manager.duplicate(entity: selected)
        
        // Сдвигаем копию, чтобы она не перекрывала оригинал
        if var transform = world.manager.getComponent(for: newEntity) as TransformComponent? {
            transform.position.x += 1.0
            world.manager.addComponent(component: transform, to: newEntity)
        }
        
        // Выделяем новую копию
        selectedEntity = newEntity
        
        // Если это был свет — обновляем буферы, иначе свет визуально не сдвинется
        if (world.manager.getComponent(for: newEntity) as LightComponent?) != nil {
            world.rebuildLightBuffers()
        }
        
    }
    
    func deleteSelectedEntity() {
        guard let selected = selectedEntity else { return }
        
        // Проверяем, был ли это свет (чтобы обновить буферы)
        let wasLight = world.manager.getComponent(for: selected) as LightComponent? != nil
        
        // Удаляем сущность и всех её детей
        world.manager.removeEntity(selected)
        
        // Сбрасываем выделение
        selectedEntity = nil
        
        // Если удалили свет — пересобираем буфер освещения
        if wasLight {
            world.rebuildLightBuffers()
        }
        
        print("🔴 Deleted entity \(selected)")
    }
    
    // Добавление примитива (Куб, Сфера и т.д.)
    func addPrimitive(_ primitive: Primitive) {
        let name = String(describing: primitive)
        let newEntity = ModelLoader.loadPrimitive(type: primitive, named: name, manager: world.manager, device: device, textureController: world.textureController)
        
        // Ставим перед камерой
        positionInFrontOfCamera(entity: newEntity)
        
        // Выделяем его
        selectedEntity = newEntity
    }
    
    // Добавление USDZ модели
    func addModel(named modelName: String) {
        let newEntity = ModelLoader.loadModel(named: modelName,
                                              from: project?.modelsURL, 
                                              manager: world.manager,
                                              device: device,
                                              textureController: world.textureController)
        positionInFrontOfCamera(entity: newEntity)
        selectedEntity = newEntity
    }
    
    // Вспомогательная функция: ставит объект в 5 метрах перед камерой
    private func positionInFrontOfCamera(entity: Entity) {
        guard let camTransform = world.manager.getComponent(for: world.activeCameraID) as TransformComponent? else { return }
        
        // Вектор взгляда камеры (вперёд)
        let forward = camTransform.rotationQuat.act([0, 0, 1])
        let spawnPos = camTransform.position + forward * 5.0
        
        if var transform = world.manager.getComponent(for: entity) as TransformComponent? {
            transform.position = spawnPos
            world.manager.addComponent(component: transform, to: entity)
        }
    }
    
    /// Возвращает список всех .usdz моделей в бандле
    func availableModels() -> [String] {
        guard let modelsDir = project?.modelsURL else { return [] }
        print("📂 Ищу модели по пути: \(modelsDir.path)")
        
        do {
            let files = try FileManager.default.contentsOfDirectory(
                at: modelsDir,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
            let models = files
                .filter { ["usdz", "usda", "obj"].contains($0.pathExtension.lowercased()) }
                .map { $0.lastPathComponent }
                .sorted()
            print("✅ Найдено моделей: \(models)")
            return models
        } catch {
            print("❌ Ошибка чтения папки: \(error)")
            return []
        }
    }

    
    /// Возвращает список имен всех текстур в бандле (без расширения)
    func availableTextures() -> [String] {
        guard let texturesDir = project?.texturesURL else { return [] }
        return scanFiles(in: texturesDir, extensions: ["png", "jpg", "jpeg", "hdr"])
    }
    
    private func scanFiles(in directory: URL, extensions: [String]) -> [String] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else { return [] }
        
        return files
            .filter { extensions.contains($0.pathExtension.lowercased()) }
            .map { $0.lastPathComponent }
            .sorted()
    }
    
    func applyTexture(name: String, type: TextureIndices) {
        guard let selected = selectedEntity else { return }
        let materialTargets = [selected] + world.manager.children(of: selected)
        
        for entity in materialTargets {
            guard var material = world.manager.getComponent(for: entity) as MaterialComponent? else { continue }
            
            if name.isEmpty {
                // Если передали пустую строку — удаляем текстуру (None)
                switch type {
                case BaseColor: material.textures.baseColor = nil; material.baseColorTextureName = nil
                case NormalTexture: material.textures.normal = nil; material.normalTextureName = nil
                case RoughnessTexture: material.textures.roughness = nil; material.roughnessTextureName = nil
                case MetallicTexture: material.textures.metallic = nil; material.metalicTextreName = nil
                case AOTexture: material.textures.ambientOcclusion = nil; material.aoTextureName = nil
                case OpacityTexture: material.textures.opacity = nil; material.opacityTextureName = nil
                default: break
                }
            } else {
                // Если передали имя — загружаем
                material.setTexture(name: name, type: type, device: device, textureController: world.textureController)
            }
            
            world.manager.addComponent(component: material, to: entity)
        }
    }
    
    func addSunLight() {
        let entity = world.manager.createEntity()
        
        // Задаем начальный поворот (например, 45 градусов наклона)
        let pitch = Float(45.0 * .pi / 180.0)
        let yaw = Float(30.0 * .pi / 180.0)
        let initialQuat = simd_quatf(angle: yaw, axis: SIMD3<Float>(0, 1, 0)) * simd_quatf(angle: pitch, axis: SIMD3<Float>(1, 0, 0))
        
        // Вычисляем направление из этого кватерниона
        let direction = normalize(simd_act(initialQuat, SIMD3<Float>(0, 1, 0)))
        
        var light = Light()
        light.type = Sun
        light.position = direction
        light.color = [1.0, 1.0, 1.0]
        light.intensity = 1.0
        light.specularColor = [1.0, 1.0, 1.0]
        
        let lightComponent = LightComponent(light: light, castsShadows: true)
        world.manager.addComponent(component: lightComponent, to: entity)
        
        // Настраиваем Transform с тем же кватернионом
        guard let camTransform = world.manager.getComponent(for: world.activeCameraID) as TransformComponent? else { return }
        
        // Вектор взгляда камеры (вперёд)
        let forward = camTransform.rotationQuat.act([0, 0, 1])
        let spawnPos = camTransform.position + forward * 5.0
        
        
        var transform = TransformComponent(position: spawnPos) // ставим гизмо в удобное место над сценой
        transform.rotationQuat = initialQuat
        world.manager.addComponent(component: transform, to: entity)
        
        world.setCastsShadows(true, for: entity)
        world.rebuildLightBuffers()
        selectedEntity = entity
    }

    
    func addPointLight() {
        let entity = world.manager.createEntity()
        var light = Light()
        light.type = Point
        light.position = [0, 2, 0] // Светит с высоты 2 метра
        light.color = [1.0, 0.8, 0.5] // Теплый свет
        light.intensity = 5.0
        light.attenuation = [1.0, 0.09, 0.032] // Стандартное затухание
        light.specularColor = [1.0, 1.0, 1.0]
        
        world.manager.addComponent(component: LightComponent(light: light, castsShadows: false), to: entity)
        world.manager.addComponent(component: TransformComponent(position: light.position), to: entity)
        
        world.rebuildLightBuffers()
        selectedEntity = entity
    }
    
    
    func syncSunLightWithTransform(entity: Entity) {
        guard let transform = world.manager.getComponent(for: entity) as TransformComponent?,
              var lightComp = world.manager.getComponent(for: entity) as LightComponent?,
              lightComp.light.type == Sun else { return }
        
        // Превращаем поворот Transform в вектор направления солнца
        let newDirection = normalize(simd_act(transform.rotationQuat, SIMD3<Float>(0, 1, 0)))
        
        // Обновляем буферы только если угол реально изменился
        if simd_distance_squared(lightComp.light.position, newDirection) > 0.00001 {
            lightComp.light.position = newDirection
            world.manager.addComponent(component: lightComp, to: entity)
            world.rebuildLightBuffers()
        }
    }
}

