//
//  Input.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 30.11.2026.
//

import AppKit

@MainActor
final class EditorInput {
    static let shared = EditorInput()
    
    private var _pickRequest: CGPoint?
    var gizmoCaptured: Bool = false
    var duplicateRequested: Bool = false
    var deleteRequested: Bool = false
    
    private init() {
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            // Если пользователь печатает название объекта в InspectorPanel — не перехватываем клавиши!
            if let responder = NSApp.keyWindow?.firstResponder, responder is NSTextView {
                return event
            }
            
            // Cmd + D -> Дублировать сущность
            if event.modifierFlags.contains(.command),
               event.charactersIgnoringModifiers?.lowercased() == "d" {
                Task { @MainActor in
                    self?.duplicateRequested = true
                }
                return nil
            }
            
            // Backspace (51) или Forward Delete (117) -> Удалить сущность
            if event.keyCode == 51 || event.keyCode == 117 {
                Task { @MainActor in
                    self?.deleteRequested = true
                }
                return nil
            }
            
            return event
        }
    }
    
    func requestPick(at point: CGPoint) {
        _pickRequest = point
    }
    
    func consumePickRequest() -> CGPoint? {
        defer { _pickRequest = nil }
        return _pickRequest
    }
    
    func consumeDuplicateRequest() -> Bool {
        defer { duplicateRequested = false }
        return duplicateRequested
    }
    
    func consumeDeleteRequest() -> Bool {
        defer { deleteRequested = false }
        return deleteRequested
    }
}
