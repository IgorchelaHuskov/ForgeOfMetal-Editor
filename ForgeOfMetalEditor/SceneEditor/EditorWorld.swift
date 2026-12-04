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
    var gameCameraID: Entity?
    var selectedEntity: Entity?
    
    let world: World
    let device: MTLDevice
    let textureController = TextureController()
    
    init(device: MTLDevice, sceneURL: URL?) {
        self.device = device
        self.world = World(device: device)
        if let url = sceneURL {
            do {
                try world.loadScene(from: url, textureController: textureController)
                
                self.gameCameraID = world.activeCameraID
            } catch {
                print("⚠️ Scene load failed: \(error)")
            }
        }
        
        setupEditorCameras()
        world.systems = [
            FreeFlyCameraSystem(),
            ShadowCameraSystem(),
            AnimationSystem()
        ]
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
        let newEntity = ModelLoader.loadPrimitive(type: primitive, named: name, manager: world.manager, device: device, textureController: textureController)
        
        // Ставим перед камерой
        positionInFrontOfCamera(entity: newEntity)
        
        // Выделяем его
        selectedEntity = newEntity
    }
    
    // Добавление USDZ модели
    func addModel(named modelName: String) {
        let newEntity = ModelLoader.loadModel(named: modelName, manager: world.manager, device: device, textureController: textureController)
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
        var names: [String] = []
        
        // Ищем и USDZ, и USDA
        let usdzPaths = Bundle.main.paths(forResourcesOfType: "usdz", inDirectory: nil)
        let usdaPaths = Bundle.main.paths(forResourcesOfType: "usda", inDirectory: nil)
        
        let allPaths = usdzPaths + usdaPaths
        names = allPaths.compactMap { URL(fileURLWithPath: $0).lastPathComponent }
        
        return names.sorted()
    }
    
    /// Возвращает список имен всех текстур в бандле (без расширения)
    func availableTextures() -> [String] {
        let extensions = ["png", "jpg", "jpeg"]
        var textureNames: Set<String> = []
        
        for ext in extensions {
            let paths = Bundle.main.paths(forResourcesOfType: ext, inDirectory: nil)
            for path in paths {
                let name = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
                textureNames.insert(name)
            }
        }
        return Array(textureNames).sorted()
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
                material.setTexture(name: name, type: type, device: device, textureController: textureController)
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
