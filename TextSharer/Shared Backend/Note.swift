import Foundation
import SwiftData
import SwiftUI

@Model
class Note {
    var content: Data // For storing NSAttributedString
    var name: String
    var created: Date
    var edited: Date
    var isPinned: Bool
    var isLocked: Bool

    init(content: NSAttributedString, name: String = "New Note") {
        // Convert NSAttributedString to Data for storage
        self.content = (try? content.data(from: NSRange(location: 0, length: content.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtfd])) ?? Data()
        self.name = name
        created = Date()
        edited = Date()
        isPinned = false
        isLocked = false

        #if os(iOS)
            // Schedule sync on main actor for iOS only
            Task { @MainActor in
                NoteSyncManager.shared.sendNoteToWatch(self)
            }
        #endif
    }

    var attributedContent: NSAttributedString {
        if let attributedString = try? NSAttributedString(data: content, options: [.documentType: NSAttributedString.DocumentType.rtfd], documentAttributes: nil) {
            return attributedString
        }
        return NSAttributedString(string: "Error loading note content")
    }

    func update(with newContent: NSAttributedString) {
        if let data = try? newContent.data(from: NSRange(location: 0, length: newContent.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtfd]) {
            content = data
            edited = Date()

            #if os(iOS)
                // Schedule sync on main actor for iOS only
                Task { @MainActor in
                    NoteSyncManager.shared.sendNoteToWatch(self)
                }
            #endif
        }
    }
}
