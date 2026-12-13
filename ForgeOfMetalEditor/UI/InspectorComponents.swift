//
//  InspectorComponents.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 13.12.2026.
//

import Foundation
import SwiftUI
import Engine

// MARK: - Секция с раскрытием

struct CollapsibleSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: () -> Content
    @State private var expanded: Bool = true

    init(_ title: String, icon: String, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { expanded.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(.caption2.bold())
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .frame(width: 10)
                    Image(systemName: icon)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(title).font(.subheadline.bold())
                    Spacer()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(Color.primary.opacity(0.05))

            if expanded {
                VStack(alignment: .leading, spacing: 10) { content() }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 10)
            }

            Divider()
        }
    }
}

// MARK: - Одно числовое поле

struct FloatField: View {
    @Binding var value: Float
    var format: String = "%.3f"
    var minimum: Float? = nil

    @State private var text: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField("", text: $text)
            .textFieldStyle(.roundedBorder)
            .controlSize(.small)
            .focused($focused)
            .onAppear { syncFromValue() }
            .onSubmit { commit() }
            .onChange(of: focused) { _, f in if !f { commit() } }
            .onChange(of: value) { _, _ in if !focused { syncFromValue() } }
    }

    private func syncFromValue() {
        text = (value == value.rounded())
            ? String(Int(value))
            : String(format: format, value)
    }

    private func commit() {
        if let v = Float(text) {
            value = minimum.map { max($0, v) } ?? v
        }
        syncFromValue()
    }
}

// MARK: - Вектор XYZ с цветными осями

struct Vector3Field: View {
    let label: String
    @Binding var value: SIMD3<Float>
    var minimum: Float? = nil

    var body: some View {
        HStack(spacing: 6) {
            if !label.isEmpty {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 80, alignment: .leading)
            }
            axis("X", $value.x, .red)
            axis("Y", $value.y, .green)
            axis("Z", $value.z, .blue)
        }
    }

    private func axis(_ name: String, _ binding: Binding<Float>, _ tint: Color) -> some View {
        HStack(spacing: 2) {
            Text(name)
                .font(.caption2.bold())
                .foregroundStyle(tint)
                .frame(width: 10)
            FloatField(value: binding, minimum: minimum)
        }
    }
}

// MARK: - Слайдер со значением

struct SliderRow: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var format: String = "%.2f"

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption)
                .frame(width: 90, alignment: .leading)
            Slider(value: $value, in: range)
            Text(String(format: format, value))
                .font(.caption.monospacedDigit())
                .frame(width: 42, alignment: .trailing)
        }
    }
}

// MARK: - Строка текстуры

struct TextureRow: View {
    let title: String
    let currentName: String?
    let hasTexture: Bool
    let onChoose: () -> Void
    let onClear: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption)
                .frame(width: 90, alignment: .leading)

            Group {
                if let name = currentName, !name.isEmpty {
                    Text(name).foregroundStyle(.blue)
                } else if hasTexture {
                    Text("Embedded (USDZ)").foregroundStyle(.secondary)
                } else {
                    Text("None").foregroundStyle(.gray)
                }
            }
            .font(.caption)
            .lineLimit(1)

            Spacer(minLength: 4)

            Button(action: onChoose) {
                Image(systemName: "folder")
            }
            .buttonStyle(.borderless)
            .help("Choose texture")

            Button(action: onClear) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
            .disabled(!hasTexture && (currentName ?? "").isEmpty)
        }
    }
}
