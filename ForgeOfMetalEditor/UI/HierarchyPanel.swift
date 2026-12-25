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
    @State private var selectedCategory: Category? = nil   
    @State private var collapsed: Set<Category> = []

    // MARK: - Категории

    enum Category: String, CaseIterable {
        case lights, models, npcs, patrol, groups, other

        var title: String {
            switch self {
            case .lights: return "Lights"
            case .models: return "Models"
            case .npcs:   return "NPCs"
            case .patrol: return "Patrol Points"
            case .groups: return "Groups"
            case .other:  return "Other"
            }
        }

        var icon: String {
            switch self {
            case .lights: return "lightbulb.fill"
            case .models: return "cube.fill"
            case .npcs:   return "figure.walk"
            case .patrol: return "mappin.and.ellipse"
            case .groups: return "rectangle.stack.fill"
            case .other:  return "square.dashed"
            }
        }

        var color: Color {
            switch self {
            case .lights: return .yellow
            case .models: return .blue
            case .npcs:   return .purple
            case .patrol: return .pink
            case .groups: return .gray
            case .other:  return .secondary
            }
        }
    }

    // MARK: - Секция (категория + сущности)

    private struct Section: Identifiable {
        let category: Category
        let entities: [Entity]
        var id: String { category.rawValue }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            header
            searchBar
            filterChips
            Divider()
            list
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    // MARK: - Header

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

    // MARK: - Search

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
        .padding(.bottom, 4)
    }

    // MARK: - Filter chips

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                chip(category: nil, title: "All", icon: "square.grid.2x2", color: .primary)
                ForEach(Category.allCases, id: \.self) { cat in
                    let count = countOf(cat)
                    if count > 0 {
                        chip(category: cat,
                             title: "\(cat.title) (\(count))",
                             icon: cat.icon,
                             color: cat.color)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
    }

    private func chip(category: Category?, title: String, icon: String, color: Color) -> some View {
        let isActive = (selectedCategory == category)
        return Button {
            withAnimation(.easeInOut(duration: 0.12)) {
                selectedCategory = category
            }
        } label: {
            HStack(spacing: 3) {
                Image(systemName: icon).font(.caption2)
                Text(title).font(.caption2)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isActive ? color.opacity(0.25) : Color.primary.opacity(0.06))
            )
            .foregroundStyle(isActive ? color : .secondary)
        }
        .buttonStyle(.plain)
    }

    // MARK: - List

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 1) {
                let sections = self.sections
                if sections.isEmpty {
                    emptyState
                } else {
                    ForEach(sections) { section in
                        sectionView(section)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "tray")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text(searchText.isEmpty ? "No entities" : "No matches for \"\(searchText)\"")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    // MARK: - Section view

    private func sectionView(_ section: Section) -> some View {
        let isCollapsed = collapsed.contains(section.category)
        return VStack(alignment: .leading, spacing: 1) {
            // Заголовок секции
            Button {
                withAnimation(.easeInOut(duration: 0.12)) {
                    if isCollapsed { collapsed.remove(section.category) }
                    else { collapsed.insert(section.category) }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(.caption2.bold())
                        .rotationEffect(.degrees(isCollapsed ? 0 : 90))
                        .frame(width: 10)
                        .foregroundStyle(.secondary)

                    Image(systemName: section.category.icon)
                        .font(.caption2)
                        .foregroundStyle(section.category.color)
                        .frame(width: 16)

                    Text(section.category.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text("\(section.entities.count)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(Color.primary.opacity(0.035))

            // Сущности
            if !isCollapsed {
                ForEach(section.entities, id: \.self) { entity in
                    entityRow(entity)
                }
            }
        }
    }

    // MARK: - Row

    private func entityRow(_ entity: Entity) -> some View {
        HStack(spacing: 8) {
            Image(systemName: iconName(for: entity))
                .foregroundStyle(iconColor(for: entity))
                .frame(width: 16)
            Text(shortName(for: entity))
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 10)
        .padding(.leading, 16)  // отступ под иерархию
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(isSelected(entity) ? Color.accentColor.opacity(0.35) : .clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            let additive = NSEvent.modifierFlags.contains(.command)
            state.editorWorld?.select(entity, additive: additive)
        }
        .help("ID \(entity)")
    }

    // MARK: - Grouping logic

    private var sections: [Section] {
        // 1. Применяем поиск
        var entities = state.sceneEntities
        if !searchText.isEmpty {
            entities = entities.filter {
                shortName(for: $0).localizedCaseInsensitiveContains(searchText) ||
                "\($0)".localizedCaseInsensitiveContains(searchText)
            }
        }

        // 2. Группируем по категории
        var byCategory: [Category: [Entity]] = [:]
        for entity in entities {
            byCategory[category(for: entity), default: []].append(entity)
        }

        // 3. Собираем секции (с учётом фильтра)
        var result: [Section] = []
        for cat in Category.allCases {
            if let selected = selectedCategory, selected != cat { continue }
            guard let list = byCategory[cat], !list.isEmpty else { continue }
            let sorted = list.sorted { shortName(for: $0) < shortName(for: $1) }
            result.append(Section(category: cat, entities: sorted))
        }
        return result
    }

    private func countOf(_ category: Category) -> Int {
        state.sceneEntities.reduce(0) { acc, entity in
            acc + (self.category(for: entity) == category ? 1 : 0)
        }
    }

    private func category(for entity: Entity) -> Category {
        guard let manager = state.entityManager else { return .other }

        if manager.getComponent(for: entity) as LightComponent? != nil {
            return .lights
        }
        if manager.getComponent(for: entity) as NPCIdentityComponent? != nil {
            return .npcs
        }
        if let tag = manager.getComponent(for: entity) as TagComponent?, tag.has("npc") {
            return .npcs
        }
        if manager.getComponent(for: entity) as PatrolPointComponent? != nil {
            return .patrol
        }
        if manager.getComponent(for: entity) as GroupComponent? != nil {
            return .groups
        }
        if manager.getComponent(for: entity) as MeshComponent? != nil {
            return .models
        }
        if let firstChild = manager.children(of: entity).first,
           manager.getComponent(for: firstChild) as MeshComponent? != nil {
            return .models
        }
        return .other
    }

    // MARK: - Display helpers

    private func shortName(for entity: Entity) -> String {
        guard let manager = state.entityManager else { return "Entity_\(entity)" }

        // Явное имя — приоритет
        if let nameComp = manager.getComponent(for: entity) as NameComponent?,
           !nameComp.name.isEmpty {
            return nameComp.name
        }

        // Свет
        if let light = manager.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? "Sun Light" : "Point Light"
        }

        // NPC
        if manager.getComponent(for: entity) as NPCIdentityComponent? != nil {
            return "NPC"
        }

        // Patrol
        if let patrol = manager.getComponent(for: entity) as PatrolPointComponent? {
            return "Patrol Point (\(patrol.order))"
        }

        // Модель
        var modelName: String?
        if let meshComp = manager.getComponent(for: entity) as MeshComponent? {
            modelName = meshComp.modelName
        } else if let firstChild = manager.children(of: entity).first,
                  let childMesh = manager.getComponent(for: firstChild) as MeshComponent? {
            modelName = childMesh.modelName
        }
        if let raw = modelName, raw != "unknown" {
            let clean = raw
                .replacingOccurrences(of: "primitive:", with: "")
                .replacingOccurrences(of: ".usdz", with: "")
            return clean
        }

        return "Entity_\(entity)"
    }

    private func iconName(for entity: Entity) -> String {
        if let light = state.entityManager?.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? "sun.max.fill" : "lightbulb.fill"
        }
        if state.entityManager?.getComponent(for: entity) as NPCIdentityComponent? != nil {
            return "figure.walk"
        }
        if state.entityManager?.getComponent(for: entity) as PatrolPointComponent? != nil {
            return "mappin.and.ellipse"
        }
        if let tag = state.entityManager?.getComponent(for: entity) as TagComponent?,
           tag.has("player") {
            return "person.fill"
        }
        if state.entityManager?.getComponent(for: entity) as GroupComponent? != nil {
            return "rectangle.stack.fill"
        }
        return "cube.fill"
    }

    private func iconColor(for entity: Entity) -> Color {
        if let light = state.entityManager?.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? .yellow : .orange
        }
        if state.entityManager?.getComponent(for: entity) as NPCIdentityComponent? != nil {
            return .purple
        }
        if state.editorWorld?.world.manager.getComponent(for: entity) as PatrolPointComponent? != nil {
            return .pink
        }
        if let tag = state.entityManager?.getComponent(for: entity) as TagComponent?,
           tag.has("player") {
            return .green
        }
        if state.entityManager?.getComponent(for: entity) as GroupComponent? != nil {
            return .gray
        }
        return .blue
    }

    private func isSelected(_ entity: Entity) -> Bool {
        state.editorWorld?.selectedEntities.contains(entity) ?? false
    }
}
