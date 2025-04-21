//
//  ContentView.swift
//  TextSharer-Watch Watch App
//
//  Created by Adon Omeri on 20/4/2025.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Note.created, order: .reverse) var notes: [Note]
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(notes) { note in
                    NavigationLink {
                        NoteDetailView(note: note)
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
            }
            .navigationTitle("Notes")
        }
    }
}

#Preview {
    ContentView()
}
