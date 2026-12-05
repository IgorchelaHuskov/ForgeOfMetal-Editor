//
//  FPCameraSystem.swift
//  ECSRenderer
//
//  Created by Igorchela on 11.08.2026.
//

import Foundation
import Engine
import EngineCore
import GameController
import simd

enum EditorSettings {
    static var translationSpeed: Float { 25.0 }
    static var mouseScrollSensitivity: Float { 0.07 }
    static var mousePanSensitivity: Float { 0.003 }
}

struct FreeFlyCameraSystem: System {
    func update(manager: EntityManager, scene: World, deltaTime: Float) {
        let input = InputController.shared
        let editorInput = EditorInput.shared
        
        if input.isCommandPressed {
            return
        }
        
        // Находим сущность камеры редактора через запрос компонента (без scene.editorCameraID!)
        for (entity, var fpCamera) in manager.query(FreeFlyCameraComponent.self) {
            // Двигаем камеру, только если она сейчас активна во вьюпорте
            guard entity == scene.activeCameraID,
                  var transform = manager.getComponent(for: entity) as TransformComponent?
            else { continue }
            
            let forwardVector = normalize(SIMD3<Float>(sin(fpCamera.yaw), 0, cos(fpCamera.yaw)))
            let rightVector   = SIMD3<Float>(forwardVector.z, 0, -forwardVector.x)
            
            var direction: SIMD3<Float> = .zero
            if input.keysPressed.contains(.keyW) { direction.z += 1 }
            if input.keysPressed.contains(.keyS) { direction.z -= 1 }
            if input.keysPressed.contains(.keyA) { direction.x -= 1 }
            if input.keysPressed.contains(.keyD) { direction.x += 1 }
            
            if input.leftMouseDown && !editorInput.gizmoCaptured {
                let s = EditorSettings.mousePanSensitivity
                fpCamera.pitch += input.mouseDelta.y * s
                fpCamera.yaw   += input.mouseDelta.x * s
                let halfPi: Float = .pi / 2.0
                fpCamera.pitch = max(-halfPi, min(fpCamera.pitch, halfPi))
                input.mouseDelta = .zero
            }
            
            let yDelta = (input.mouseScroll.x + input.mouseScroll.y) * EditorSettings.mouseScrollSensitivity
            if transform.position.y + yDelta > -1 {
                transform.position.y += yDelta
            }
            input.mouseScroll = .zero
            
            let amount = deltaTime * EditorSettings.translationSpeed
            if direction != .zero {
                direction = normalize(direction)
                let moveForward = direction.z * forwardVector
                let moveRight   = direction.x * rightVector
                transform.position += (moveForward + moveRight) * amount
            }
            
            transform.rotationQuat = fpCamera.orientationQuat
            manager.addComponent(component: fpCamera, to: entity)
            manager.addComponent(component: transform, to: entity)
        }
    }
    
    func update(manager: EntityManager, scene: World, size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        // Обновляем aspect ratio у стандартного CameraComponent (его читает Renderer)
        for (entity, var cameraComponent) in manager.query(CameraComponent.self) {
            cameraComponent.aspect = Float(size.width / size.height)
            manager.addComponent(component: cameraComponent, to: entity)
        }
    }
}
