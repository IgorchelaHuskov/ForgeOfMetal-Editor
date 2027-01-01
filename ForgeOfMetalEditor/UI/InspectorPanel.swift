//
//  InspectorPanel.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 13.12.2026.
//

import Foundation
import SwiftUI
import Engine
import EngineCore

struct InspectorPanel: View {
    let state: EditorState
    @State private var activeTab: InspectorTab = .general

    // MARK: - Табы

    enum InspectorTab: String, CaseIterable, Identifiable {
        case general, physics, visual, combat, ai

        var id: String { rawValue }

        var title: String {
            switch self {
            case .general: return "General"
            case .physics: return "Physics"
            case .visual:  return "Visual"
            case .combat:  return "Combat"
            case .ai:      return "AI"
            }
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if let scene = state.editorWorld,
               let selected = scene.selectedEntity {
                entityBanner(entity: selected)
                Divider()
                tabPicker
                Divider()
                tabContent(for: selected)
            } else {
                emptyState
            }
        }
        .background(.ultraThinMaterial)
        // Автоматически переключаемся на нужный таб при смене выделения
        .onChange(of: state.editorWorld?.selectedEntity) { _, newEntity in
            if let entity = newEntity {
                activeTab = suggestedTab(for: entity)
            }
        }
    }

    // MARK: - Верхняя шапка

    private var header: some View {
        HStack {
            Text("Inspector").font(.headline)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: - Баннер выделенной сущности

    private func entityBanner(entity: Entity) -> some View {
        HStack(spacing: 8) {
            Image(systemName: entityIcon(entity))
                .foregroundStyle(entityIconColor(entity))
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 1) {
                Text(entityDisplayName(entity))
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Text("ID \(entity)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(0.04))
    }

    // MARK: - Переключатель табов

    private var tabPicker: some View {
        Picker("", selection: $activeTab) {
            ForEach(InspectorTab.allCases) { tab in
                Text(tab.title).tag(tab)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    // MARK: - Контент активного таба

    @ViewBuilder
    private func tabContent(for entity: Entity) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                switch activeTab {
                case .general:
                    NameSection(entity: entity, state: state)
                    TransformSection(entity: entity, state: state)
                    TagSection(entity: entity, state: state)

                case .physics:
                    PhysicsSection(entity: entity, state: state)
                    RigidBodySection(entity: entity, state: state)

                case .visual:
                    MaterialSection(entity: entity, state: state)
                    if (state.entityManager?
                        .getComponent(for: entity) as LightComponent?) != nil {
                        LightSection(entity: entity, state: state)
                    }

                case .ai:
                    PatrolPointSection(entity: entity, state: state)
                    NPCIdentitySection(entity: entity, state: state)
                    
                case .combat:
                    AttackSection(entity: entity, state: state)
                    HealthSection(entity: entity, state: state)
                    NPCPerceptionSection(entity: entity, state: state)
                }

                Spacer(minLength: 40)
            }
        }
    }

    // MARK: - Пустое состояние (ничего не выбрано)

    private var emptyState: some View {
        ScrollView {
            VStack {
                ContentUnavailableView(
                    "No Selection",
                    systemImage: "cursorarrow",
                    description: Text("Select an entity to edit its properties.")
                )
                .padding(.top, 40)

                SceneEnvironmentSection(state: state)

                Spacer(minLength: 40)
            }
        }
    }

    // MARK: - Умный выбор стартового таба

    private func suggestedTab(for entity: Entity) -> InspectorTab {
        guard let manager = state.entityManager else { return .general }
        
        // Attack/Health/MeleeTrace → Combat
        if manager.getComponent(for: entity) as AttackComponent? != nil { return .combat }
        if manager.getComponent(for: entity) as HealthComponent? != nil { return .combat }
        
        // NPC / Patrol Point → AI
        if manager.getComponent(for: entity) as NPCIdentityComponent? != nil { return .ai }
            if manager.getComponent(for: entity) as PatrolPointComponent? != nil { return .ai }
            if manager.getComponent(for: entity) as NPCPerceptionComponent? != nil { return .ai }
        
        // Свет → Visual
        if manager.getComponent(for: entity) as LightComponent? != nil { return .visual }
        
        // Всё остальное → General
        return .general
    }

    // MARK: - Имя / иконка для баннера

    private func entityDisplayName(_ entity: Entity) -> String {
        guard let manager = state.entityManager else { return "Entity_\(entity)" }

        if let nameComp = manager.getComponent(for: entity) as NameComponent? {
            return nameComp.name
        }
        if let light = manager.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? "Sun Light" : "Point Light"
        }
        if manager.getComponent(for: entity) as PatrolPointComponent? != nil {
            return "Patrol Point"
        }
        if manager.getComponent(for: entity) as NPCIdentityComponent? != nil {
            return "NPC"
        }
        return "Entity_\(entity)"
    }

    private func entityIcon(_ entity: Entity) -> String {
        guard let manager = state.entityManager else { return "cube.fill" }

        if let light = manager.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? "sun.max.fill" : "lightbulb.fill"
        }
        if manager.getComponent(for: entity) as NPCIdentityComponent? != nil {
            return "figure.walk"
        }
        if manager.getComponent(for: entity) as PatrolPointComponent? != nil {
            return "mappin.and.ellipse"
        }
        if let tagComp = manager.getComponent(for: entity) as TagComponent?,
           tagComp.has("player") {
            return "person.fill"
        }
        return "cube.fill"
    }

    private func entityIconColor(_ entity: Entity) -> Color {
        guard let manager = state.entityManager else { return .blue }

        if let light = manager.getComponent(for: entity) as LightComponent? {
            return light.light.type == Sun ? .yellow : .orange
        }
        if manager.getComponent(for: entity) as NPCIdentityComponent? != nil {
            return .purple
        }
        if manager.getComponent(for: entity) as PatrolPointComponent? != nil {
            return .pink
        }
        if let tagComp = manager.getComponent(for: entity) as TagComponent?,
           tagComp.has("player") {
            return .green
        }
        return .blue
    }
}
