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
import MyFirstGameGameplay

@Observable
class EditorWorld {
    var editorCameraID: Entity!
    var gameCameraID:   Entity?
    var project:        GameProject?
    var currentSceneURL:    URL?
    
    var selectedEntities: [Entity] = []
    var selectedEntity: Entity? {
        get { selectedEntities.first }
        set {
            if let newValue = newValue {
                selectedEntities = [newValue]
            } else {
                selectedEntities = []
            }
        }
    }
    
    let world:  World
    let device: MTLDevice
    let library: MTLLibrary
    
    var playWorld: World?
    var playSceneManager: SceneManager?   // тип скрыт, чтобы Editor пока не знал о SceneManager
    
    init(device: MTLDevice, library: MTLLibrary,  project: GameProject? = nil, sceneURL: URL? = nil) {
        self.device             = device
        self.library            = library
        self.project            = project
        self.currentSceneURL    = sceneURL
        self.world              = World(device: device, library: library)
        
        if let url = sceneURL { loadScene(from: url) }
        
        world.systems = [
            NPCMoverSystem(),
            PhysicsSystem(),
            CameraAspectSystem(),
            FreeFlyCameraSystem(),
            ShadowCameraSystem(),
            AnimationSystem()
        ]
        world.rebuildLightBuffers()
    }
    
    @discardableResult
    func saveCurrentScene() -> Bool {
        let url = currentSceneURL ?? FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("saved_scene.json")

        do {
            try SceneSaver.save(
                scene: world,
                manager: world.manager,
                cameraID: gameCameraID,
                to: url
            )
            print("✅ Saved → \(url.path)")
            return true
        } catch {
            print("⚠️ Save error: \(error)")
            return false
        }
    }
    
    func startPlay() -> Bool {
        guard let sceneURL = currentSceneURL,
              let project = project else {
            print("⚠️ startPlay: нет сцены или проекта")
            return false
        }
        guard playWorld == nil else { return true }

        // 1. Сохранить правки, чтобы Play увидел их (тот же метод, что и кнопка Save)
        guard saveCurrentScene() else {
            print("⚠️ startPlay: не удалось сохранить сцену — Play отменён")
            return false
        }

        // 2. Изолированный мир — editorWorld.world не трогаем
        let pw = World(device: device, library: library)
        pw.textureController.baseAssetsURL = project.resourcesURL

        // 3. Bootstrap игры
        let sm = SceneManager(
            into: pw,
            device: device,
            library: library,
            sceneURL: sceneURL,
            resourcesURL: project.resourcesURL
        )
        pw.rebuildLightBuffers()

        self.playWorld = pw
        self.playSceneManager = sm
        self.selectedEntities = []

        InputController.shared.setMouseCaptured(true)
        print("▶️ Play started on \(sceneURL.lastPathComponent)")
        return true
    }

    func stopPlay() {
        guard playWorld != nil else { return }

        playWorld = nil
        playSceneManager = nil

        InputController.shared.setMouseCaptured(false)
        InputController.shared.touchLocation = nil
        InputController.shared.touchDelta = nil
        InputController.shared.leftMouseDown = false
        InputController.shared.mouseScroll = .zero

        // Редакторская камера снова активна
        if let cam = editorCameraID {
            world.activeCameraID = cam
        }
        world.rebuildLightBuffers()

        print("⏹ Play stopped")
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
        transform.position = [0, 2, 0] // Ставим рядом с деревней!
        world.manager.addComponent(component: transform, to: editorCameraID)
        
        // По умолчанию включаем TPS камеру
        world.activeCameraID = editorCameraID
    }
    
    func select(_ entity: Entity, additive: Bool = false) {
        if additive {
            if selectedEntities.contains(entity) {
                selectedEntities.removeAll { $0 == entity }
            } else {
                selectedEntities.append(entity)
            }
        } else {
            selectedEntities = [entity]
        }
    }
    
    func groupSelectedEntities() {
        guard selectedEntities.count > 1 else { return }
        
        // 1. Создаём пустую сущность-группу
        let group = world.manager.createEntity()
        world.manager.addComponent(component: GroupComponent(), to: group)
        
        // 2. Считаем среднее мировое положение выделенных (для гизмо)
        var sumPos = float3.zero
        for e in selectedEntities {
            let world = world.manager.worldMatrix(for: e)
            sumPos += world.columns.3.xyz
        }
        let center = sumPos / Float(selectedEntities.count)
        
        // 3. Ставим группу в центр
        var groupTransform = TransformComponent()
        groupTransform.position = center
        world.manager.addComponent(component: groupTransform, to: group)
        
        // 4. Прикрепляем всех к группе, СОХРАНЯЯ МИРОВЫЕ ТРАНСФОРМЫ
        for e in selectedEntities {
            world.manager.attach(child: e, to: group, keepWorldTransform: true)
        }
    
        // 5. Выделяем группу (теперь гизмо двигает всю группу целиком)
        selectedEntities = [group]
    }
    
    func ungroupSelectedEntity() {
        guard let selected = selectedEntity,
              let childrenComp = world.manager.getComponent(for: selected) as ChildrenComponent?,
              !childrenComp.children.isEmpty
        else {
            print("⚠️ Ungroup: выбранная сущность не является группой")
            return
        }
        
        // 1. Запоминаем детей (копируем массив, т.к. будем менять ChildrenComponent)
        let children = childrenComp.children
        
        // 2. Отвязываем каждого ребёнка от группы, СОХРАНЯЯ мировую позицию
        for child in children {
            world.manager.detach(child: child, keepWorldTransform: true)
        }
        
        // 3. Удаляем саму пустышку-группу (она уже никому не нужна)
        world.manager.removeEntity(selected)
        
        // 4. Выделяем всех бывших детей, чтобы пользователь сразу их видел
        selectedEntities = children
        
        print("📦 Разгруппировано \(children.count) объектов из Entity \(selected)")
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
    
    func addPatrolPoint() {
        let entity = world.manager.createEntity()
        world.manager.addComponent(component: TransformComponent(position: [0, 0, 0]), to: entity)
        world.manager.addComponent(component: NameComponent("Patrol Point"), to: entity)
        world.manager.addComponent(component: PatrolPointComponent(order: 0, routeID: "default"), to: entity)
        select(entity)
    }
    
    // Добавление примитива (Куб, Сфера и т.д.)
    func addPrimitive(_ primitive: Primitive) {
        let name = String(describing: primitive)
        let newEntity = ModelLoader.loadPrimitive(type: primitive,
                                                  named: name,
                                                  manager: world.manager,
                                                  device: device,
                                                  library: library,
                                                  textureController: world.textureController)
        
        // Ставим перед камерой
        positionInFrontOfCamera(entity: newEntity)
        
        // Выделяем его
        selectedEntity = newEntity
    }
    
    func addTerrain() {
        let newEntity = ModelLoader.loadTerrain(manager: world.manager, device: device, library: library)
        
        // Ставим перед камерой (как ты делаешь для кубов)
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
                                              library: library,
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
            material.initializeMaterials(library: library, device: device)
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
        light.color = [1.0, 0.8, 0.5]
        light.intensity = 5.0

        light.attenuation = [1.0, 0.09, 0.032]
        light.specularColor = [1.0, 1.0, 1.0]
        light.radius = 7.0

        guard let camTransform = world.manager.getComponent(for: world.activeCameraID) as TransformComponent? else { return }
        let forward  = camTransform.rotationQuat.act([0, 0, 1])
        let spawnPos = camTransform.position + forward * 5.0
        light.position = spawnPos

        world.manager.addComponent(component: LightComponent(light: light, castsShadows: false), to: entity)
        world.manager.addComponent(component: TransformComponent(position: spawnPos), to: entity)
        
        // ★ ФИКС: Если икосаэдр не загружен — загружаем его сейчас
        if world.manager.getComponent(for: world.icosahedron) as MeshComponent? == nil {
            world.icosahedron = ModelLoader.loadPrimitive(
                type: .sphere,
                named: "icosahedron",
                manager: world.manager,
                device: device,
                library: library,
                textureController: world.textureController
            )
        }
        
        world.rebuildLightBuffers()
        selectedEntity = entity
    }
    
    func addTriggerZone() {
        let trigger = world.manager.createEntity()
        var transform = TransformComponent()
        if let camTransform = world.manager.getComponent(for: world.activeCameraID) as TransformComponent? {
            let forward = camTransform.rotationQuat.act([0, 0, 1])
            transform.position = camTransform.position + forward * 5.0
        }
        world.manager.addComponent(component: transform, to: trigger)
        
        var collider = ColliderComponent(shape: .box(halfExtents: [1, 1, 1]))
        collider.isTrigger = true
        world.manager.addComponent(component: collider, to: trigger)
        world.manager.addComponent(component: NameComponent("Trigger"), to: trigger)
        
        var tags = TagComponent()
        tags.tags.insert("trigger")
        world.manager.addComponent(component: tags, to: trigger)
        selectedEntity = trigger
    }
    
    
    func syncLightWithTransform(entity: Entity) {
        guard let transform = world.manager.getComponent(for: entity) as TransformComponent?,
              var lightComp   = world.manager.getComponent(for: entity) as LightComponent? else { return }

        switch lightComp.light.type {
        case Sun:
            let dir = normalize(simd_act(transform.rotationQuat, SIMD3<Float>(0, 1, 0)))
            guard simd_distance_squared(lightComp.light.position, dir) > 1e-5 else { return }
            lightComp.light.position = dir
        case Point:
            guard simd_distance_squared(lightComp.light.position, transform.position) > 1e-5 else { return }
            lightComp.light.position = transform.position
        default: return
        }
        world.manager.addComponent(component: lightComp, to: entity)
        world.rebuildLightBuffers()
    }
}

