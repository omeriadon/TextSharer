import WatchConnectivity
import SwiftData

@MainActor
class NoteSyncManager: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = NoteSyncManager()
    private var session: WCSession
    private var modelContext: ModelContext?
    @Published var syncInProgress = false
    @Published var lastSyncDate: Date?
    @Published var totalNotesInSync: Int = 0
    @Published var receivedNotes: Int = 0
    
    override init() {
        print("📱 [Watch] NoteSyncManager init started")
        self.session = WCSession.default
        super.init()
        
        print("📱 [Watch] Checking WCSession support")
        if WCSession.isSupported() {
            print("📱 [Watch] WCSession is supported, activating...")
            session.delegate = self
            session.activate()
        } else {
            print("⚠️ [Watch] WCSession is NOT supported!")
        }
        
        print("📱 [Watch] Attempting to create ModelContainer")
        do {
            let container = try ModelContainer(for: Note.self)
            self.modelContext = container.mainContext
            print("✅ [Watch] ModelContainer created successfully")
        } catch {
            print("❌ [Watch] Failed to create ModelContainer: \(error.localizedDescription)")
        }
        print("📱 [Watch] NoteSyncManager init completed")
    }
    
    private func handleApplicationContext(_ applicationContext: [String: Any]) {
        if let syncInProgress = applicationContext["syncInProgress"] as? Bool {
            self.syncInProgress = syncInProgress
            print("📱 [Watch] Sync in progress: \(syncInProgress)")
        }
        
        if let lastSync = applicationContext["lastSync"] as? Date {
            self.lastSyncDate = lastSync
            print("📱 [Watch] Last sync date updated: \(lastSync)")
        }
        
        if let totalNotes = applicationContext["totalNotes"] as? Int {
            self.totalNotesInSync = totalNotes
            print("📱 [Watch] Total notes in sync: \(totalNotes)")
        }
    }
    
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        print("📱 [Watch] Session activation completed with state: \(activationState.rawValue)")
        if let error = error {
            print("❌ [Watch] Session activation error: \(error.localizedDescription)")
        }
        
        // Check application context after activation
        let context = session.applicationContext
        print("📱 [Watch] Application context after activation: \(context)")
        
        Task { @MainActor in
            if !context.isEmpty {
                self.handleApplicationContext(context)
            }
        }
    }
    
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        print("📱 [Watch] Received message")
        print("📱 [Watch] Message contents: \(message)")
        
        Task { @MainActor in
            print("📱 [Watch] Processing received note in MainActor context")
            await processReceivedNote(message)
        }
    }
    
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        print("📱 [Watch] Received application context update: \(applicationContext)")
        Task { @MainActor in
            if let syncInProgress = applicationContext["syncInProgress"] as? Bool {
                self.syncInProgress = syncInProgress
                if syncInProgress {
                    self.receivedNotes = 0 // Reset counter at start of sync
                }
            }
            
            if let lastSync = applicationContext["lastSync"] as? Date {
                self.lastSyncDate = lastSync
            }
            
            if let totalNotes = applicationContext["totalNotes"] as? Int {
                self.totalNotesInSync = totalNotes
            }
            
            print("📱 [Watch] Sync status - In Progress: \(self.syncInProgress), Received: \(self.receivedNotes)/\(self.totalNotesInSync)")
        }
    }
    
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String : Any]) {
        print("📱 [Watch] Received userInfo message")
        print("📱 [Watch] UserInfo raw contents: \(userInfo)")
        
        Task { @MainActor in
            print("📱 [Watch] Processing received note in MainActor context")
            await processReceivedNote(userInfo)
        }
    }
    
    @MainActor
    private func processReceivedNote(_ message: [String: Any]) async {
        guard let noteDict = message["note"] as? [String: Any] else {
            print("❌ [Watch] Failed to get note dictionary from message")
            print("❌ [Watch] Available keys in message: \(message.keys)")
            return
        }
        print("✅ [Watch] Successfully extracted note dictionary")
        
        guard let name = noteDict["name"] as? String,
              let content = noteDict["content"] as? Data,
              let created = noteDict["created"] as? Date,
              let edited = noteDict["edited"] as? Date,
              let isPinned = noteDict["isPinned"] as? Bool,
              let isLocked = noteDict["isLocked"] as? Bool else {
            print("❌ [Watch] Failed to extract required note properties:")
            print("- name: \(type(of: noteDict["name"]))")
            print("- content: \(type(of: noteDict["content"]))")
            print("- created: \(type(of: noteDict["created"]))")
            print("- edited: \(type(of: noteDict["edited"]))")
            print("- isPinned: \(type(of: noteDict["isPinned"]))")
            print("- isLocked: \(type(of: noteDict["isLocked"]))")
            return
        }
        
        guard let modelContext = self.modelContext else {
            print("❌ [Watch] ModelContext is nil!")
            return
        }
        
        do {
            let descriptor = FetchDescriptor<Note>(
                predicate: #Predicate<Note> { note in
                    note.created == created
                }
            )
            do {
                
                print("[Watch] Fetching note with predicate: \(created)")
                    let existingNotes = try modelContext.fetch(descriptor)
                    print("[Watch] Fetched notes: \(existingNotes.count)")


                
                if let existingNote = existingNotes.first {
                    print("📱 [Watch] Updating existing note: \(existingNote.name)")
                    existingNote.name = name
                    existingNote.content = content
                    existingNote.edited = edited
                    existingNote.isPinned = isPinned
                    existingNote.isLocked = isLocked
                } else {
                    print("📱 [Watch] Creating new note: \(name)")
                    let attributedString = (try? NSAttributedString(data: content,
                                                                    options: [.documentType: NSAttributedString.DocumentType.rtfd],
                                                                    documentAttributes: nil)) ?? NSAttributedString(string: "")
                    let note = Note(content: attributedString, name: name)
                    note.created = created
                    note.edited = edited
                    note.isPinned = isPinned
                    note.isLocked = isLocked
                    modelContext.insert(note)
                }

                
            } catch {
                print("[Watch] ERROR: \(error)")
            }
            
            
            try modelContext.save()
            print("✅ [Watch] Note saved successfully")
            receivedNotes += 1
            print("📱 [Watch] Progress: \(receivedNotes)/\(totalNotesInSync) notes")
            
        } catch {
            print("❌ [Watch] Error saving note: \(error)")
        }
    }
}
