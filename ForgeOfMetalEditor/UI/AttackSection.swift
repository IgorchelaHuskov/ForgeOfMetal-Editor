//
//  AttackSection.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 28.12.2026.
//


import SwiftUI
import Engine
import EngineCore

struct AttackSection: View {
    let entity: Entity
    let state: EditorState

    var body: some View {
        CollapsibleSection("Attack", icon: "flame.fill") {
            if attack() != nil {
                damageField
                rangeField
                cooldownField
                hitStartField
                hitEndField
                hitWindowHint

                Button(role: .destructive) {
                    state.entityManager?.removeComponent(AttackComponent.self, from: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Remove Attack", systemImage: "trash").font(.caption)
                }
                .buttonStyle(.borderless)
            } else {
                Button {
                    state.entityManager?.addComponent(component: AttackComponent(), to: entity)
                    state.notifyComponentChanged()
                } label: {
                    Label("Add Attack", systemImage: "plus.circle").font(.caption)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    // MARK: - Поля ввода

    private var damageField: some View {
        row("Damage", binding: Binding(
            get: { attack()?.damage ?? 25 },
            set: { newValue in
                guard var a = attack() else { return }
                a.damage = max(0, newValue)
                state.entityManager?.addComponent(component: a, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var rangeField: some View {
        row("Range", binding: Binding(
            get: { attack()?.range ?? 2.0 },
            set: { newValue in
                guard var a = attack() else { return }
                a.range = max(0.1, newValue)
                state.entityManager?.addComponent(component: a, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var cooldownField: some View {
        row("Cooldown", binding: Binding(
            get: { attack()?.cooldown ?? 0.8 },
            set: { newValue in
                guard var a = attack() else { return }
                a.cooldown = max(0.05, newValue)
                state.entityManager?.addComponent(component: a, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var hitStartField: some View {
        row("Hit Start", binding: Binding(
            get: { attack()?.hitStartRatio ?? 0.4 },
            set: { newValue in
                guard var a = attack() else { return }
                a.hitStartRatio = min(1.0, max(0.0, newValue))
                state.entityManager?.addComponent(component: a, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    private var hitEndField: some View {
        row("Hit End", binding: Binding(
            get: { attack()?.hitEndRatio ?? 0.7 },
            set: { newValue in
                guard var a = attack() else { return }
                a.hitEndRatio = min(1.0, max(0.0, newValue))
                state.entityManager?.addComponent(component: a, to: entity)
                state.notifyComponentChanged()
            }
        ))
    }

    // MARK: - Общий layout строки "label + поле ввода"

    private func row(_ label: String, binding: Binding<Float>) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption)
                .frame(width: 90, alignment: .leading)

            FloatField(value: binding, format: "%.3f")
        }
    }

    // MARK: - Подсказка про окно удара

    private var hitWindowHint: some View {
        let hs = attack()?.hitStartRatio ?? 0.4
        let he = attack()?.hitEndRatio ?? 0.7
        let duration = attack()?.currentAttackDuration ?? 0

        let text: String
        if duration > 0 {
            let startSec = hs * duration
            let endSec = he * duration
            text = String(format: "Окно: %.0f%%–%.0f%% = %.2f–%.2f сек",
                          hs * 100, he * 100, startSec, endSec)
        } else {
            text = String(format: "Окно: %.0f%%–%.0f%% (длительность клипа неизвестна — запустите атаку)",
                          hs * 100, he * 100)
        }

        return Text(text)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.top, 2)
    }

    // MARK: - Хелпер

    private func attack() -> AttackComponent? {
        state.entityManager?.getComponent(for: entity) as AttackComponent?
    }
}
