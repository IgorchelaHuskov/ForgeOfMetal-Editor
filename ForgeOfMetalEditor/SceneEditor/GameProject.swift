//
//  GameProject.swift
//  ForgeOfMetalEditor
//
//  Created by Igorchela on 04.12.2026.
//

import Foundation

import Foundation

struct GameProject: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let rootURL: URL
    
    var resourcesURL: URL {
        let fm = FileManager.default
        
        // 1. Выбрали саму папку Resources
        if rootURL.lastPathComponent == "Resources" {
            return rootURL
        }
        
        // 2. Папка Resources лежит прямо внутри (например, выбрали Sources/MyFirstGame)
        let direct = rootURL.appendingPathComponent("Resources", isDirectory: true)
        if fm.fileExists(atPath: direct.path) {
            return direct
        }
        
        // 3. Ищем папку Resources на 1–2 уровня ниже (сработает и для MyFirstGame, и для Sources)
        if let enumerator = fm.enumerator(
            at: rootURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            for case let url as URL in enumerator {
                // Не уходим глубже 3 уровней, чтобы не тормозить на больших папках
                if enumerator.level > 3 {
                    enumerator.skipDescendants()
                    continue
                }
                if url.lastPathComponent == "Resources" {
                    return url
                }
            }
        }
        
        return direct
    }

    
    var scenesURL: URL {
        resourcesURL.appendingPathComponent("Scenes", isDirectory: true)
    }
    
    var modelsURL: URL {
        resourcesURL.appendingPathComponent("Models", isDirectory: true)
    }
    
    var texturesURL: URL {
        resourcesURL.appendingPathComponent("Textures", isDirectory: true)
    }
    
    /// Создаёт базовую структуру папок, если её ещё нет
    func ensureDirectoriesExist() throws {
        let fm = FileManager.default
        for url in [resourcesURL, scenesURL, modelsURL, texturesURL] {
            if !fm.fileExists(atPath: url.path) {
                try fm.createDirectory(at: url, withIntermediateDirectories: true)
            }
        }
    }
}
