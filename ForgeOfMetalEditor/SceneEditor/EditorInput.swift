//
//  Input.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 30.11.2026.
//

import AppKit
import Engine
import GameController

@MainActor
final class EditorInput {
    static let shared = EditorInput()
    
    private var _pickRequest: CGPoint?
    var gizmoCaptured: Bool = false
    var duplicateRequested: Bool = false
    var deleteRequested: Bool = false
    var isCommandPressed: Bool = false
    var groupRequested: Bool = false
    var ungroupRequested: Bool = false
    
    private init() {
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            if let responder = NSApp.keyWindow?.firstResponder, responder is NSTextView {
                return event
            }
            
            Task { @MainActor in
                let isCmd = event.modifierFlags.contains(.command)
                self?.isCommandPressed = isCmd
                // ★ СИНХРОНИЗИРУЕМ С ДВИЖКОМ
                InputController.shared.isCommandPressed = isCmd
                
                // Если зажат Cmd — чистим WASD, чтобы камера не ехала
                if isCmd {
                    InputController.shared.keysPressed.remove(.keyW)
                    InputController.shared.keysPressed.remove(.keyA)
                    InputController.shared.keysPressed.remove(.keyS)
                    InputController.shared.keysPressed.remove(.keyD)
                }
            }
            
            // Cmd + D
            if event.type == .keyDown,
               event.modifierFlags.contains(.command),
               event.charactersIgnoringModifiers?.lowercased() == "d" {
                Task { @MainActor in self?.duplicateRequested = true }
                return nil
            }
            
            if event.type == .keyDown,
               event.modifierFlags.contains(.command),
               event.charactersIgnoringModifiers?.lowercased() == "g" {
                Task { @MainActor in
                    if event.modifierFlags.contains(.shift) {
                        self?.ungroupRequested = true
                    } else {
                        self?.groupRequested = true
                    }
                }
                return nil
            }
            
            // Delete
            if event.type == .keyDown && (event.keyCode == 51 || event.keyCode == 117) {
                Task { @MainActor in self?.deleteRequested = true }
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
    
    func consumeGroupRequest() -> Bool {
        defer { groupRequested = false }
        return groupRequested
    }

    func consumeUngroupRequest() -> Bool {  
        defer { ungroupRequested = false }
        return ungroupRequested
    }
}
