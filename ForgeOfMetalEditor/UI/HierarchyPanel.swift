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
    @State private var searchText = ""

    private var filtered: [Entity] {
        guard !searchText.isEmpty else { return state.sceneEntities }
        return state.sceneEntities.filter {
            displayName(for: $0).localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            searchBar
            Divider()
            list
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text("Hierarchy").font(.headline)
            Spacer()

            Button { state.editorWorld?.groupSelectedEntities() } label: {
                Image(systemName: "rectangle.stack.badge.plus")
            }
            .buttonStyle(.borderless)
            .help("Group Selected (⌘G)")
            .disabled((state.editorWorld?.selectedEntities.count ?? 0) < 2)

            Button { state.editorWorld?.ungroupSelectedEntity() } label: {
                Image(systemName: "rectangle.stack.badge.minus")
            }
            .buttonStyle(.borderless)
            .help("Ungroup (⌘⇧G)")
            .disabled(state.selectedEntity == nil)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var searchBar: some View {
        HStack(spacing: 4) {
            Image(systemName: "magnifyingglass")
                .font(.caption).foregroundStyle(.secondary)
            TextField("Search…", text: $searchText)
                .textFieldStyle(.plain)
                .font(.caption)
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .padding(.horizontal, 8)
        .padding(.bottom, 6)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 1) {
                ForEach(filtered, id: \.self) { entityRow($0) }
            }
            .padding(4)
        }
    }

    private func entityRow(_ entity: Entity) -> some View {
        HStack(spacing: 8) {
            Image(systemName: iconName(for: entity))
                .foregroundStyle(iconColor(for: entity))
                .frame(width: 16)
            Text(displayName(for: entity)).lineLimit(1)
            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(isSelected(entity) ? Color.accentColor.opacity(0.35) : .clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            let additive = NSEvent.modifierFlags.contains(.command)
            state.editorWorld?.select(entity, additive: additive)
        }
    }

    private func isSelected(_ entity: Entity) -> Bool {
        state.editorWorld?.selectedEntities.contains(entity) ?? false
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
