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
    
    private var escapeMonitor: Any?
    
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
        
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            // 53 = kVK_Escape
            if event.keyCode == 53, self.state.isPlaying {
                Task { @MainActor in
                    self.exitPlayMode()
                }
                return nil  // съедаем событие, чтобы не было системного «бипа»
            }
            return event
        }
    }
    
    deinit {
        if let m = escapeMonitor {
            NSEvent.removeMonitor(m)
        }
    }
    
    private func exitPlayMode() {
        editorWorld.stopPlay()
        state.isPlaying = false
    }
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        renderer.mtkView(view, drawableSizeWillChange: size)
    }
    
    func draw(in view: MTKView) {
        let currentTime = CFAbsoluteTimeGetCurrent()
        let deltaTime = Float(currentTime - lastTime)
        lastTime = currentTime
        let size = view.drawableSize

        // ─── PLAY MODE ───
        if state.isPlaying, let playWorld = editorWorld.playWorld {
            playWorld.update(size: size)
            playWorld.update(deltaTime: deltaTime)
            renderer.draw(in: view,
                          manager: playWorld.manager,
                          scene: playWorld,
                          selectedEntityID: 0)   // 0 = без подсветки
            return
        }

        // ─── EDIT MODE ─── (существующий код без изменений)
        let world = editorWorld.world

        if let selected = editorWorld.selectedEntity {
            editorWorld.syncLightWithTransform(entity: selected)
        }
        world.update(size: size)
        world.update(deltaTime: deltaTime)

        if let pickPoint = EditorInput.shared.consumePickRequest() {
            if let hit = renderer.tiledRenderPass.readEntityID(at: pickPoint) {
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

        let selectedID = editorWorld.selectedEntity.map { $0 + 1 } ?? 0
        renderer.draw(in: view,
                      manager: world.manager,
                      scene: world,
                      selectedEntityID: selectedID)
    }
}
