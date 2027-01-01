//
//  EditorToolbar.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 13.12.2026.
//

import Foundation
import SwiftUI
import Engine

// MARK: - Верхняя панель

struct EditorToolbar: View {
    let editor: EditorState

    var body: some View {
        HStack(spacing: 10) {
            Button(action: { editor.openProject() }) {
                Label("Open Project", systemImage: "folder")
            }
            .controlSize(.small)

            if let project = editor.currentProject {
                Label(project.name, systemImage: "doc.text")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else {
                Label("No project", systemImage: "exclamationmark.triangle")
                    .font(.subheadline)
                    .foregroundStyle(.orange)
            }

            Spacer()

            Button(action: {
                editor.editorWorld?.saveCurrentScene()
            }) {
                Label("Save", systemImage: "square.and.arrow.down")
            }
            .controlSize(.small)
            .disabled(editor.currentProject == nil)
            .keyboardShortcut("s", modifiers: .command)
            
            Button {
                if editor.isPlaying {
                    editor.editorWorld?.stopPlay()
                    editor.isPlaying = false
                } else {
                    if editor.editorWorld?.startPlay() == true {
                        editor.isPlaying = true
                    }
                }
            } label: {
                Label(editor.isPlaying ? "Stop" : "Play",
                      systemImage: editor.isPlaying ? "stop.fill" : "play.fill")
            }
            .keyboardShortcut(.space, modifiers: [.command])   // Cmd+Space как в Unity
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Нижняя панель

struct AddEntityToolbar: View {
    let editor: EditorState
    
    var body: some View {
        HStack(spacing: 8) {
            Menu {
                Button { add { editor.editorWorld?.addPrimitive(.cube) } }
                label: { Label("Cube", systemImage: "cube") }
                Button { add { editor.editorWorld?.addPrimitive(.sphere) } }
                label: { Label("Sphere", systemImage: "circle") }
                Button { add { editor.editorWorld?.addPrimitive(.plane) } }
                label: { Label("Plane", systemImage: "rectangle") }
                Divider()
                Button { add { editor.editorWorld?.addTerrain() } }
                label: { Label("Terrain", systemImage: "mountain.2") }
            } label: {
                Label("Add Mesh", systemImage: "cube")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            
            Menu {
                Button { add { editor.editorWorld?.addSunLight() } }
                label: { Label("Sun", systemImage: "sun.max") }
                Button { add { editor.editorWorld?.addPointLight() } }
                label: { Label("Point Light", systemImage: "lightbulb") }
            } label: {
                Label("Add Light", systemImage: "lightbulb")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            
            Menu {
                Button { add { editor.editorWorld?.addTriggerZone() } }
                label: { Label("Trigger", systemImage: "sun.max") }
            } label: {
                Label("Add Trigger", systemImage: "sensor.tag.radiowaves.forward")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            
            Button {
                add { editor.editorWorld?.addPatrolPoint() }
            } label: {
                Label("Patrol Point", systemImage: "mappin.and.ellipse")
            }
            .controlSize(.small)
            
            Button(action: addModel) {
                Label("Add Model…", systemImage: "cube.transparent")
            }
            .disabled(editor.currentProject == nil)
            
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
    }
    
    private func add(_ action: () -> Void) {
        action()
        editor.notifyComponentChanged()
    }
    
    private func addModel() {
        if let path = editor.pickAsset(
            in: editor.currentProject?.modelsURL,
            allowedExtensions: ["usdz", "usda", "usdc"],
            title: "Выберите 3D-модель"
        ) {
            editor.editorWorld?.addModel(named: path)
            editor.notifyComponentChanged()
        }
    }
}
