//
//  GameController.swift
//  ECSRenderer
//
//  Created by Igorchela on 07.08.2026.
//

import MetalKit
import Engine

@MainActor
final class EditorController: NSObject, MTKViewDelegate {
    let renderer: Renderer
    let state: EditorState
    let editorWorld: EditorWorld
    
    var lastTime: Double = CFAbsoluteTimeGetCurrent()
    
    init(metalView: MTKView, state: EditorState) {
        self.state = state
        
        // 1. Renderer сам создает MTLDevice и MTLLibrary
        self.renderer = Renderer(metalView: metalView)
        let sceneURL = Bundle.main.url(forResource: "scene", withExtension: "json")
        // 2. Создаем EditorWorld (он внутри себя создает чистый World и загружает сцену)
        self.editorWorld = EditorWorld(device: Renderer.device, library: Renderer.library, sceneURL: sceneURL)
        self.state.editorWorld = self.editorWorld
        
        super.init()
        
        metalView.delegate = self
        if metalView.drawableSize.width > 0 && metalView.drawableSize.height > 0 {
            mtkView(metalView, drawableSizeWillChange: metalView.drawableSize)
        }
        
        // Подключаем оверлей гизмо (если у Renderer открыт library/device)
        renderer.tiledRenderPass.overlays.append(GizmoOverlay(library: Renderer.library, device: Renderer.device, editorWorld: editorWorld))
        if let colliderOverlay = try? ColliderOverlay(device: Renderer.device, library: Renderer.library) {
            renderer.tiledRenderPass.overlays.append(colliderOverlay)
        }
    }
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        renderer.mtkView(view, drawableSizeWillChange: size)
        editorWorld.world.update(size: size)
    }
    
    func draw(in view: MTKView) {
        let currentTime = CFAbsoluteTimeGetCurrent()
        let deltaTime = Float(currentTime - lastTime)
        lastTime = currentTime
        
        let world = editorWorld.world
        
        if let selected = editorWorld.selectedEntity {
            editorWorld.syncLightWithTransform(entity: selected)
        }
        
        // 1. Обновляем камеры/системы
        world.update(deltaTime: deltaTime)
        
        // 2. Обрабатываем действия редактора через EditorWorld (а не через World!)
        if let pickPoint = EditorInput.shared.consumePickRequest() {
            if let hit = renderer.tiledRenderPass.readEntityID(at: pickPoint) {
                // Cmd+клик = мультивыделение
                let additive = NSEvent.modifierFlags.contains(.command)
                state.editorWorld?.select(hit, additive: additive)
            } else {
                state.editorWorld?.selectedEntities = []
            }
        }
        
        if EditorInput.shared.consumeDuplicateRequest() {
            editorWorld.duplicateSelectedEntity()
            state.notifyComponentChanged()
        }
        
        if EditorInput.shared.consumeDeleteRequest() {
            editorWorld.deleteSelectedEntity()
            state.notifyComponentChanged()
        }
        
        if EditorInput.shared.consumeGroupRequest() {
            state.editorWorld?.groupSelectedEntities()
        }

        if EditorInput.shared.consumeUngroupRequest() {
            state.editorWorld?.ungroupSelectedEntity()
        }
        
        // 3. Рисуем чистый World, передавая ID выделенного объекта для подсветки
        let selectedID = editorWorld.selectedEntity.map { $0 + 1 } ?? 0
        renderer.draw(in: view, manager: world.manager, scene: world, selectedEntityID: selectedID)
    }
}
