//
//  HierarchyPanel.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 02.12.2026.
//

import SwiftUI
import Engine
import EngineCore

struct HierarchyPanel: View {
    var state: EditorState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Scene Hierarchy")
                .font(.headline)
            
            List(state.sceneEntities, id: \.self) { entity in
                HStack(spacing: 8) {
                    Image(systemName: iconName(for: entity))
                        .foregroundStyle(iconColor(for: entity))
                        .frame(width: 16)
                    
                    Text(displayName(for: entity))
                        .lineLimit(1)
                    
                    Spacer()
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(state.selectedEntity == entity ? Color.accentColor.opacity(0.3) : Color.clear)
                )
                .contentShape(Rectangle()) // Чтобы кликалась вся строка, а не только текст
                .onTapGesture {
                    state.selectedEntity = entity
                }
            }
            .listStyle(.plain)
            .frame(height: 220) // Фиксированная высота как в Blender справа сверху
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)
        }
    }
    
    // Определяем имя объекта
    private func displayName(for entity: Entity) -> String {
        guard let manager = state.entityManager else { return "Entity_\(entity)" }
        
        // 1. Если это источник света
        if let light = manager.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? "Sun Light (\(entity))" : "Point Light (\(entity))"
        }
        
        // 2. Ищем MeshComponent на самой сущности или на первом ребёнке (для USDZ)
        var modelName: String?
        if let meshComp = manager.getComponent(for: entity) as MeshComponent? {
            modelName = meshComp.modelName
        } else if let firstChild = manager.children(of: entity).first,
                  let childMesh = manager.getComponent(for: firstChild) as MeshComponent? {
            modelName = childMesh.modelName
        }
        
        // 3. Если нашли имя модели — делаем его красивым: "bell-tower.usdz" -> "bell-tower (51)"
        if let rawName = modelName, rawName != "unknown" {
            let cleanName = rawName
                .replacingOccurrences(of: "primitive:", with: "")
                .replacingOccurrences(of: ".usdz", with: "")
            return "\(cleanName) (\(entity))"
        }
        
        return "Entity_\(entity)"
    }


    
    // Подбираем иконку по типу объекта
    private func iconName(for entity: Entity) -> String {
        if let light = state.entityManager?.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? "sun.max.fill" : "lightbulb.fill"
        }
        return "cube.fill"
    }
    
    // Цвет иконки для наглядности
    private func iconColor(for entity: Entity) -> Color {
        if let light = state.entityManager?.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? .yellow : .orange
        }
        return .blue
    }
}
