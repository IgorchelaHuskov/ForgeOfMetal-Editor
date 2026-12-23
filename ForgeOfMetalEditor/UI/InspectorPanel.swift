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

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Inspector").font(.headline)
                Spacer()
                if let selected = state.editorWorld?.selectedEntity {
                    Text("ID \(selected)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let scene = state.editorWorld,
                       let selected = scene.selectedEntity {
                        
                        NameSection(entity: selected, state: state)
                        TagSection(entity: selected, state: state) 
                        TransformSection(entity: selected, state: state)
                        MaterialSection(entity: selected, state: state)
                        PhysicsSection(entity: selected, state: state)      // Collider — форма
                        RigidBodySection(entity: selected, state: state)    // RigidBody — динамика
                        PatrolPointSection(entity: selected, state: state)
                        NPCIdentitySection(entity: selected, state: state)
                        
                        if (state.entityManager?
                            .getComponent(for: selected) as LightComponent?) != nil {
                            LightSection(entity: selected, state: state)
                        }
                        
                        
                    } else {
                        ContentUnavailableView(
                            "No Selection",
                            systemImage: "cursorarrow",
                            description: Text("Select an entity to edit its properties.")
                        )
                        .padding(.top, 40)
                        
                        SceneEnvironmentSection(state: state)
                    }
                    
                    Spacer(minLength: 40)
                }
            }
        }
        .background(.ultraThinMaterial)
    }
}
