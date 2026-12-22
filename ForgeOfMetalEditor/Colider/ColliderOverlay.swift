//
//  ColliderOverlay.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 13.12.2026.
//

import MetalKit
import simd
import GameController
import Engine
import EngineCore

public struct DebugLineVertex {
    public var position: SIMD3<Float>
    public var color: SIMD4<Float>
}

final class ColliderOverlay: TiledPassOverlay {
    private let pipelineState: MTLRenderPipelineState
    private let depthState: MTLDepthStencilState?
    
    private var vertexBuffer: MTLBuffer?
    private var vertexBufferCapacity: Int = 0
    
    // Цвета: зелёный для обычных коллайдеров, жёлтый для триггеров
    private let normalColor = SIMD4<Float>(0.1, 0.9, 0.3, 1.0)
    private let triggerColor = SIMD4<Float>(1.0, 0.8, 0.1, 1.0)
    
    let device: MTLDevice
    
    init(device: MTLDevice, library: MTLLibrary) throws {
        self.device = device
        self.pipelineState = PipelineStates.createDebugLinePSO(library: library, device: device )
        
        let depthDesc = MTLDepthStencilDescriptor()
        depthDesc.depthCompareFunction = .lessEqual
        depthDesc.isDepthWriteEnabled  = false
        self.depthState = device.makeDepthStencilState(descriptor: depthDesc)
    }
    
    func render(encoder: any MTLRenderCommandEncoder, scene: Engine.World, uniforms: Uniforms, params: Params) {
        var vertices: [DebugLineVertex] = []
        
        for (_, collider, transform) in scene.manager.query(ColliderComponent.self, TransformComponent.self) {
            let color = collider.isTrigger ? triggerColor : normalColor
            let center = transform.position + transform.rotationQuat.act(collider.offset)
            let rot = transform.rotationQuat
            let scale = collider.useTransformScale ? transform.scaleVec : SIMD3<Float>(repeating: 1.0)

            
            switch collider.shape {
            case .box(let halfExtents):
                appendBox(to: &vertices, center: center, half: halfExtents * scale, rot: rot, color: color)
                
            case .sphere(let radius):
                let r = radius * max(scale.x, max(scale.y, scale.z))
                appendSphere(to: &vertices, center: center, radius: r, rot: rot, color: color)
                
            case .capsule(let radius, let halfHeight):
                let r = radius * max(scale.x, scale.z)
                let h = halfHeight * scale.y
                appendCapsule(to: &vertices, center: center, radius: r, halfHeight: h, rot: rot, color: color)
            }
        }
        
        guard !vertices.isEmpty else { return }
        
        let byteLength = vertices.count * MemoryLayout<DebugLineVertex>.stride
        
        // Пересоздаём буфер только если текущих вершин больше, чем вмещает буфер
        if vertexBuffer == nil || byteLength > vertexBufferCapacity {
            vertexBufferCapacity = max(byteLength * 2, 16 * 1024) // минимум 16 КБ с запасом
            vertexBuffer = device.makeBuffer(length: vertexBufferCapacity, options: .storageModeShared)
        }
        
        guard let vertexBuffer else { return }
        
        // Копируем вершины в MTLBuffer через memcpy
        vertices.withUnsafeBytes { rawBuffer in
            if let baseAddress = rawBuffer.baseAddress {
                memcpy(vertexBuffer.contents(), baseAddress, byteLength)
            }
        }
        
        encoder.setRenderPipelineState(pipelineState)
        if let depthState { encoder.setDepthStencilState(depthState) }
        
        var uniforms = uniforms
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: UniformsBuffer.index)
        encoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
        encoder.drawPrimitives(type: .line, vertexStart: 0, vertexCount: vertices.count)
    }
    
    
    
    // MARK: - Геометрия примитивов
    
    private func addLine(_ v: inout [DebugLineVertex], _ a: SIMD3<Float>, _ b: SIMD3<Float>, _ color: SIMD4<Float>) {
        v.append(DebugLineVertex(position: a, color: color))
        v.append(DebugLineVertex(position: b, color: color))
    }
    
    private func appendBox(to v: inout [DebugLineVertex], center: SIMD3<Float>, half: SIMD3<Float>, rot: simd_quatf, color: SIMD4<Float>) {
        // 8 углов локального бокса
        let corners: [SIMD3<Float>] = [
            [-half.x, -half.y, -half.z], [ half.x, -half.y, -half.z],
            [ half.x, -half.y,  half.z], [-half.x, -half.y,  half.z],
            [-half.x,  half.y, -half.z], [ half.x,  half.y, -half.z],
            [ half.x,  half.y,  half.z], [-half.x,  half.y,  half.z]
        ].map { center + rot.act($0) }
        
        // 12 рёбер
        let edges = [
            (0,1), (1,2), (2,3), (3,0), // низ
            (4,5), (5,6), (6,7), (7,4), // верх
            (0,4), (1,5), (2,6), (3,7)  // стойки
        ]
        for (i, j) in edges { addLine(&v, corners[i], corners[j], color) }
    }
    
    private func appendSphere(to v: inout [DebugLineVertex], center: SIMD3<Float>, radius: Float, rot: simd_quatf, color: SIMD4<Float>) {
        // 3 перпендикулярных кольца (XY, XZ, YZ)
        appendCircle(to: &v, center: center, radius: radius, axis1: rot.act([1,0,0]), axis2: rot.act([0,1,0]), color: color)
        appendCircle(to: &v, center: center, radius: radius, axis1: rot.act([1,0,0]), axis2: rot.act([0,0,1]), color: color)
        appendCircle(to: &v, center: center, radius: radius, axis1: rot.act([0,1,0]), axis2: rot.act([0,0,1]), color: color)
    }
    
    private func appendCapsule(to v: inout [DebugLineVertex], center: SIMD3<Float>, radius: Float, halfHeight: Float, rot: simd_quatf, color: SIMD4<Float>) {
        let up = rot.act([0, 1, 0])
        let right = rot.act([1, 0, 0])
        let forward = rot.act([0, 0, 1])
        
        let topCenter = center + up * halfHeight
        let bottomCenter = center - up * halfHeight
        
        // Верхнее и нижнее кольца цилиндра
        appendCircle(to: &v, center: topCenter, radius: radius, axis1: right, axis2: forward, color: color)
        appendCircle(to: &v, center: bottomCenter, radius: radius, axis1: right, axis2: forward, color: color)
        
        // 4 вертикальные линии цилиндра
        for dir in [right, -right, forward, -forward] {
            addLine(&v, topCenter + dir * radius, bottomCenter + dir * radius, color)
        }
        
        // Полусферы сверху и снизу (дуги)
        appendArc(to: &v, center: topCenter, radius: radius, axis1: right, axis2: up, startAngle: 0, endAngle: .pi, color: color)
        appendArc(to: &v, center: topCenter, radius: radius, axis1: forward, axis2: up, startAngle: 0, endAngle: .pi, color: color)
        appendArc(to: &v, center: bottomCenter, radius: radius, axis1: right, axis2: -up, startAngle: 0, endAngle: .pi, color: color)
        appendArc(to: &v, center: bottomCenter, radius: radius, axis1: forward, axis2: -up, startAngle: 0, endAngle: .pi, color: color)
    }
    
    private func appendCircle(to v: inout [DebugLineVertex], center: SIMD3<Float>, radius: Float, axis1: SIMD3<Float>, axis2: SIMD3<Float>, color: SIMD4<Float>) {
        appendArc(to: &v, center: center, radius: radius, axis1: axis1, axis2: axis2, startAngle: 0, endAngle: .pi * 2, color: color)
    }
    
    private func appendArc(to v: inout [DebugLineVertex], center: SIMD3<Float>, radius: Float, axis1: SIMD3<Float>, axis2: SIMD3<Float>, startAngle: Float, endAngle: Float, color: SIMD4<Float>) {
        let segments = 24
        let step = (endAngle - startAngle) / Float(segments)
        for i in 0..<segments {
            let a0 = startAngle + Float(i) * step
            let a1 = a0 + step
            let p0 = center + (axis1 * cos(a0) + axis2 * sin(a0)) * radius
            let p1 = center + (axis1 * cos(a1) + axis2 * sin(a1)) * radius
            addLine(&v, p0, p1, color)
        }
    }
}


