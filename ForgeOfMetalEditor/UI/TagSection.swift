//
//  TagSection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 14.12.2026.
//


//
//  TagSection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 14.12.2026.
//


import SwiftUI
import Engine
import EngineCore

struct TagSection: View {
    let entity: Entity
    let state: EditorState

    @State private var newTagText: String = ""

    var body: some View {
        CollapsibleSection("Tags", icon: "tag.fill") {
            tagChips
            Divider().padding(.vertical, 2)
            playerToggle
            addTagField
        }
    }

    // MARK: - Текущие теги в виде «чипов»

    @ViewBuilder
    private var tagChips: some View {
        let tags = tagComponent()?.tags.sorted() ?? []
        if tags.isEmpty {
            Text("No tags")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            HStack(spacing: 4) {
                ForEach(tags, id: \.self) { tag in
                    tagChip(tag)
                }
                Spacer()
            }
        }
    }

    private func tagChip(_ tag: String) -> some View {
        HStack(spacing: 3) {
            Text(tag)
                .font(.caption2.weight(.medium))
            Button {
                removeTag(tag)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(tagColor(for: tag).opacity(0.18))
        .foregroundStyle(tagColor(for: tag))
        .clipShape(Capsule())
    }

    private func tagColor(for tag: String) -> Color {
        tag == "player" ? .green : .accentColor
    }

    // MARK: - Главный переключатель «Player»

    private var playerToggle: some View {
        Toggle(isOn: Binding(
            get: { hasTag("player") },
            set: { isPlayer in
                if isPlayer { addTag("player") } else { removeTag("player") }
            }
        )) {
            HStack(spacing: 6) {
                Image(systemName: "person.fill")
                    .foregroundStyle(.green)
                Text("Player")
                    .font(.caption.weight(.medium))
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
    }

    // MARK: - Добавление нового тега

    private var addTagField: some View {
        HStack(spacing: 4) {
            TextField("Add tag…", text: $newTagText)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .onSubmit { commitNewTag() }

            Button {
                commitNewTag()
            } label: {
                Image(systemName: "plus.circle.fill")
            }
            .buttonStyle(.borderless)
            .disabled(cleanedNewTag.isEmpty || hasTag(cleanedNewTag))
            .help("Add tag")
        }
    }

    private var cleanedNewTag: String {
        newTagText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func commitNewTag() {
        let tag = cleanedNewTag
        guard !tag.isEmpty else { return }
        addTag(tag)
        newTagText = ""
    }

    // MARK: - Работа с TagComponent

    private func tagComponent() -> TagComponent? {
        state.entityManager?.getComponent(for: entity) as TagComponent?
    }

    private func hasTag(_ tag: String) -> Bool {
        tagComponent()?.has(tag) ?? false
    }

    private func addTag(_ tag: String) {
        var updatedTags = tagComponent() ?? TagComponent()
        updatedTags.tags.insert(tag)
        state.entityManager?.addComponent(component: updatedTags, to: entity)
        state.notifyComponentChanged()
    }

    private func removeTag(_ tag: String) {
        guard var updatedTags = tagComponent() else { return }
        updatedTags.tags.remove(tag)
        // Если тегов не осталось — компонент можно удалить целиком,
        // но оставим пустой — пустой TagComponent ничего не весит.
        state.entityManager?.addComponent(component: updatedTags, to: entity)
        state.notifyComponentChanged()
    }
}
