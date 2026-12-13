//
//  ContentView.swift
//  GooseForge
//
//  Created by Igorchela on 19.10.2026.
//

import SwiftUI
import Engine

struct ContentView: View {
    @State var editor = EditorState()

    var body: some View {
        VStack(spacing: 0) {
            EditorToolbar(editor: editor)
            Divider()

            HSplitView {
                HierarchyPanel(state: editor)
                    .frame(minWidth: 220, idealWidth: 260, maxWidth: 420)

                MetalView(editor: editor)
                    .frame(minWidth: 400, maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black)

                InspectorPanel(state: editor)
                    .frame(minWidth: 320, idealWidth: 380, maxWidth: 520)
            }
            .frame(maxHeight: .infinity)

            Divider()
            AddEntityToolbar(editor: editor)
        }
    }
}
