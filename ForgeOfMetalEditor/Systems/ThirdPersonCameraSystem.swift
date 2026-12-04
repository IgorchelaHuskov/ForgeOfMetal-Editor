//
//  ThirdPersonCameraSystem.swift
//  GooseForge
//
//  Created by Igorchela on 18.11.2026.
//

import Foundation

import Foundation
import simd
import GameController
import Engine
import EngineCore

enum Settings {
    static var rotationSpeed: Float { 4.0 }
    static var translationSpeed: Float { 25.0 }
    static var mouseScrollSensitivity: Float { 0.07 }
    static var mousePanSensitivity: Float { 0.003 }
    static var touchZoomSensitivity: Float { 10 }
}

struct ThirdPersonCameraSystem: System {
    func update(manager: EntityManager, scene: World, size: CGSize) {
        guard var cameraComponent = manager.getComponent(for: scene.activeCameraID) as ThirdPersonCameraComponent? else { return }
        cameraComponent.aspect = Float(size.width / size.height)
        manager.addComponent(component: cameraComponent, to: scene.activeCameraID)
    }
    
    func update(manager: EntityManager, scene: World, deltaTime: Float) {
        let input = InputController.shared
        let editorInput = EditorInput.shared
        
        // Ищем TPS камеру
        for (entity, camComp, transformComp) in manager.query(ThirdPersonCameraComponent.self, TransformComponent.self) {
            var cam = camComp
            var transform = transformComp
            
            // 1. Если камера не активна, пропускаем ввод
            if scene.activeCameraID != entity { continue }
            
            // 2. Ввод мыши (вращение)
            if input.leftMouseDown && !editorInput.gizmoCaptured {
                let sensitivity = Settings.mousePanSensitivity
                cam.pitch += input.mouseDelta.y * sensitivity
                cam.yaw   += input.mouseDelta.x * sensitivity
                cam.pitch = max(-.pi / 2 + 0.1, min(cam.pitch, .pi / 2 - 0.1))
                input.mouseDelta = .zero
            }
            
            // 3. Зум колесиком
            let scroll = (input.mouseScroll.x + input.mouseScroll.y) * Settings.mouseScrollSensitivity * 10
            cam.distance -= scroll
            cam.distance = max(cam.minDistance, min(cam.distance, cam.maxDistance))
            input.mouseScroll = .zero
            
            // 4. Находим игрока
            if let targetTransform = manager.getComponent(for: cam.targetEntity) as TransformComponent? {
                // Точка, вокруг которой вращаемся (чуть выше ног персонажа)
                let targetPos = targetTransform.position + SIMD3<Float>(0, 1.5, 0)
                
                // 5. Считаем позицию камеры сзади
                let rotationMatrix = float4x4(rotationYXZ: [-cam.pitch, cam.yaw, 0])
                let distanceVector = SIMD4<Float>(0, 0, -cam.distance, 0)
                let rotatedVector = rotationMatrix * distanceVector
                
                let camPos = targetPos + rotatedVector.xyz
                
                // 6. Обновляем Transform камеры
                transform.position = camPos
                transform.rotationQuat = quatFromEulerYXZ([-cam.pitch, cam.yaw, 0])
                
                // Сохраняем
                manager.addComponent(component: transform, to: entity)
                manager.addComponent(component: cam, to: entity)
            }
        }
    }
}
