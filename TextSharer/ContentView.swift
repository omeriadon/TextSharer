//
//  ContentView.swift
//  TextSharer
//
//  Created by Adon Omeri on 20/4/2025.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Note.created, order: .reverse) var notes: [Note]
    @EnvironmentObject private var syncManager: NoteSyncManager
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(notes) { note in
                    NavigationLink {
                        RichTextEditorSwiftUI(note: note)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(note.name)
                                    .font(.headline)
                                if note.isPinned {
                                    Image(systemName: "pin.fill")
                                        .foregroundStyle(.blue)
                                }
                                if note.isLocked {
                                    Image(systemName: "lock.fill")
                                        .foregroundStyle(.red)
                                }
                            }
                            Text(note.edited, style: .date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete(perform: deleteNotes)
            }
            .navigationTitle("Notes")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(syncManager.isWatchReachable ? .green : .red)
                            .frame(width: 8, height: 8)
                        Button(action: { syncManager.syncAllNotes(notes: notes) }) {
                            Image(systemName: "arrow.clockwise")
                        }
                        .disabled(!syncManager.isWatchReachable)
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: createNote) {
                        Image(systemName: "square.and.pencil")
                    }
                }
            }
        }
    }
    
    private func createNote() {
        let newNote = Note(content: NSAttributedString(string: ""))
        modelContext.insert(newNote)
        syncManager.sendNoteToWatch(newNote)
    }
    
    private func deleteNotes(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(notes[index])
        }
    }
}

#Preview {
    let container = try! ModelContainer(for: Note.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    return ContentView()
        .modelContainer(container)
}
