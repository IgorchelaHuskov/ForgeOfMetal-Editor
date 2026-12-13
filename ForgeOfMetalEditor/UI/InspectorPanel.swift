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
                        TransformSection(entity: selected, state: state)

                        if let light = state.entityManager?
                            .getComponent(for: selected) as LightComponent? {
                            LightSection(entity: selected, state: state, lightComp: light)
                        }

                        MaterialSection(entity: selected, state: state)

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
