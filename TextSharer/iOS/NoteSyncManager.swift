import WatchConnectivity
import SwiftData

@MainActor
class NoteSyncManager: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = NoteSyncManager()
    private var session: WCSession
    
    @Published var isWatchReachable = false
    
    override init() {
        print("📱 [iOS] NoteSyncManager init started")
        self.session = WCSession.default
        super.init()
        
        if WCSession.isSupported() {
            print("📱 [iOS] WCSession is supported, activating...")
            session.delegate = self
            session.activate()
        } else {
            print("⚠️ [iOS] WCSession is NOT supported!")
        }
    }
    
    private func setupInitialContext() {
        guard session.activationState == .activated else {
            print("❌ [iOS] Can't set initial context - session not activated")
            return
        }
        
        do {
            try session.updateApplicationContext(["lastSync": Date()])
            print("✅ [iOS] Initial application context set")
        } catch {
            print("❌ [iOS] Failed to set initial application context: \(error)")
        }
    }
    
    func sendNote(_ note: Note) {
        sendNoteToWatch(note)
    }
    
    func syncAllNotes(notes: [Note]) {
        guard session.activationState == .activated else {
            print("❌ [iOS] Can't sync notes - session not activated")
            return
        }
        
        guard session.isReachable else {
            print("❌ [iOS] Watch is not reachable, can't sync notes")
            return
        }
        
        print("📱 [iOS] Starting sync of \(notes.count) notes")
        
        do {
            try session.updateApplicationContext([
                "syncInProgress": true,
                "totalNotes": notes.count,
                "lastSync": Date()
            ])
            print("✅ [iOS] Sync application context set")
        } catch {
            print("❌ [iOS] Failed to set sync application context: \(error)")
            return
        }
        
        for note in notes {
            sendNoteToWatch(note)
            
            sleep(1)
        }
        
        do {
            try session.updateApplicationContext([
                "syncInProgress": false,
                "lastSync": Date(),
                "totalNotes": notes.count
            ])
            print("✅ [iOS] Sync complete application context set")
        } catch {
            print("❌ [iOS] Failed to set sync complete context: \(error)")
        }
        
        print("✅ [iOS] Finished sending all notes")
    }
    
    func sendNoteToWatch(_ note: Note) {
        guard session.activationState == .activated else {
            print("❌ [iOS] Can't send note to watch - session not activated")
            return
        }
        
        guard session.isReachable else {
            print("❌ [iOS] Watch is not reachable, can't send note to watch")
            return
        }
        
        print("📱 [iOS] Sending note '\(note.name)' to watch")
        let noteDict: [String: Any] = [
            "name": note.name,
            "content": note.content,
            "created": note.created,
            "edited": note.edited,
            "isPinned": note.isPinned,
            "isLocked": note.isLocked
        ]
        
        do {
            try session.sendMessage(["note": noteDict], replyHandler: nil) { error in
                print("❌ [iOS] Failed to send note: \(error.localizedDescription)")
            }
            print("✅ [iOS] Note sent via message")
        } catch {
            print("❌ [iOS] Failed to send note message: \(error)")
        }
    }
    
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        print("📱 [iOS] Session activation completed with state: \(activationState.rawValue)")
        if let error = error {
            print("❌ [iOS] Session activation error: \(error.localizedDescription)")
        }
        
        Task { @MainActor in
            self.isWatchReachable = session.isReachable
            print("📱 [iOS] Watch reachability updated: \(session.isReachable)")
            
            if activationState == .activated {
                self.setupInitialContext()
            }
        }
    }
    
    nonisolated func session(_ session: WCSession, didFinish userInfoTransfer: WCSessionUserInfoTransfer, error: Error?) {
        if let error = error {
            print("❌ [iOS] Failed to transfer userInfo")
        } else {
            print("✅ [iOS] UserInfo transfer completed successfully")
        }
    }
    
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {
        print("📱 [iOS] Session became inactive")
        Task { @MainActor in
            isWatchReachable = false
        }
    }
    
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        print("📱 [iOS] Session deactivated, reactivating...")
        Task { @MainActor in
            session.activate()
        }
    }
    
    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        print("📱 [iOS] Session reachability changed to: \(session.isReachable)")
        Task { @MainActor in
            self.isWatchReachable = session.isReachable
        }
    }
    
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        print("📱 [iOS] Received message: \(message)")
    }
    
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        print("📱 [iOS] Received application context: \(applicationContext)")
    }
}
