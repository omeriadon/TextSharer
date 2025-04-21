    //
    //  Text Editors.swift
    //  TextSharer
    //
    //  Created by Adon Omeri on 20/4/2025.
    //

import Foundation
import SwiftUI

struct RichTextEditor: UIViewRepresentable {
    @Binding var text: NSAttributedString
    @Binding var selectedRange: NSRange
    
    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.isEditable = true
        textView.isScrollEnabled = true
        textView.delegate = context.coordinator
        textView.backgroundColor = .clear
        textView.attributedText = text
        return textView
    }
    
    func updateUIView(_ uiView: UITextView, context: Context) {
        guard !context.coordinator.isUpdating else { return }
        
        if !uiView.attributedText.isEqual(text) {
            uiView.attributedText = text
        }
        if uiView.selectedRange != selectedRange {
            uiView.selectedRange = selectedRange
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UITextViewDelegate {
        var parent: RichTextEditor
        var isUpdating = false
        
        init(_ parent: RichTextEditor) {
            self.parent = parent
        }
        
        func textViewDidChange(_ textView: UITextView) {
            guard !isUpdating else { return }
            isUpdating = true
            
                // Create new attributed string with preserved formatting
            let newText = NSMutableAttributedString(attributedString: textView.attributedText)
            
                // Only apply formatting to newly inserted text
            if textView.selectedRange.location > 0 && newText.length > textView.selectedRange.location {
                let previousRange = NSRange(location: textView.selectedRange.location - 1, length: 1)
                newText.addAttributes(textView.attributedText.attributes(at: previousRange.location, effectiveRange: nil), range: NSRange(location: textView.selectedRange.location, length: 1))
            }
            
            DispatchQueue.main.async {
                self.parent.text = newText
                self.isUpdating = false
            }
        }
        
        func textViewDidChangeSelection(_ textView: UITextView) {
            guard !isUpdating else { return }
            DispatchQueue.main.async {
                self.parent.selectedRange = textView.selectedRange
            }
        }
    }
}

struct FormattingToolbar: View {
    @Environment(\.colorScheme) var colorScheme
    @Binding var text: NSAttributedString
    @Binding var selectedRange: NSRange
    
        // Create a shared paragraph style for monospaced text
    private let monospacedParagraphStyle: NSParagraphStyle = {
        let style = NSMutableParagraphStyle()
        style.paragraphSpacing = 4
        style.paragraphSpacingBefore = 4
        return style
    }()
    
    var body: some View {
        VStack(spacing: 0) {
                // Font styles row
            HStack(alignment: .center) {
                Spacer()
                Button(action: { applyAttributes(headerAttributes) }) {
                    Text("Title")
                        .font(.system(size: 16))
                        .fontWeight(.bold)
                }
                Spacer()
                Button(action: { applyAttributes(subtitleAttributes) }) {
                    Text("Subtitle")
                        .font(.system(size: 15))
                        .fontWeight(.bold)
                }
                Spacer()
                Button(action: { applyAttributes(bodyAttributes) }) {
                    Text("Body")
                        .font(.system(size: 14))
                }
                Spacer()
                Button(action: { applyAttributes(monoAttributes) }) {
                    Text("Mono")
                        .font(.system(size: 14))
                        .monospaced()
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(uiColor: .systemGray6))
                        .cornerRadius(4)
                }
                Spacer()
                Button(action: { applyAttributes(newYorkAttributes) }) {
                    Text("Serif")
                        .font(.system(size: 14))
                }
                Spacer()
            }
            .padding(4)
            
            
            
            Divider()
            
                // Colors row
            HStack(alignment: .center) {
                Spacer()
                ForEach(TextColor.allCases, id: \.self) { textColor in
                    Button(action: { applyColor(textColor) }) {
                        Circle()
                            .fill(textColor.color)
                            .frame(height: 20)
                    }
                    Spacer()
                }
            }
            .padding(.vertical, 4)
            
            
        }
        .background(.bar)
    }
    
    private func applyAttributes(_ attributes: [NSAttributedString.Key: Any]) {
        guard selectedRange.length > 0 else { return }
        let mutableText = NSMutableAttributedString(attributedString: text)
        
            // Apply attributes to the entire selection at once instead of character by character
        var mergedAttributes = attributes
        
            // Add background and paragraph style for monospaced text
        if let font = attributes[.font] as? UIFont,
           font === monoFont {
            mergedAttributes[.backgroundColor] = UIColor.systemGray6
            mergedAttributes[.paragraphStyle] = monospacedParagraphStyle
            
                // Preserve existing color if any
            if let existingColor = mutableText.attributes(at: selectedRange.location, effectiveRange: nil)[.foregroundColor] {
                mergedAttributes[.foregroundColor] = existingColor
            }
        }
        
        mutableText.setAttributes(mergedAttributes, range: selectedRange)
        text = mutableText
    }
    
    private func applyColor(_ textColor: TextColor) {
        guard selectedRange.length > 0 else { return }
        let mutableText = NSMutableAttributedString(attributedString: text)
        let newColorAttributes = colorAttributes(for: textColor, in: colorScheme)
        
            // Apply color to the entire selection at once
        var existingAttributes = mutableText.attributes(at: selectedRange.location, effectiveRange: nil)
        existingAttributes[.foregroundColor] = newColorAttributes[.foregroundColor]
        mutableText.setAttributes(existingAttributes, range: selectedRange)
        
        text = mutableText
    }
}

struct RichTextEditorSwiftUI: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) private var dismiss
    @Bindable var note: Note
    @State private var selectedRange = NSRange()
    @State private var showNameEdit = false
    
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                RichTextEditor(text: Binding(
                    get: { note.attributedContent },
                    set: { note.update(with: $0) }
                ), selectedRange: $selectedRange)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .systemBackground))
                .cornerRadius(8)
                .shadow(radius: 1)
                .padding()
                
                
                FormattingToolbar(text: Binding(
                    get: { note.attributedContent },
                    set: { note.update(with: $0) }
                ), selectedRange: $selectedRange)
            }
            
            .navigationTitle(note.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { showNameEdit = true }) {
                        Image(systemName: "pencil")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { note.isPinned.toggle() }) {
                        Image(systemName: note.isPinned ? "pin.fill" : "pin")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { note.isLocked.toggle() }) {
                        Image(systemName: note.isLocked ? "lock.fill" : "lock.open")
                    }
                }
                
                
            }
            
            .alert("Rename Note", isPresented: $showNameEdit) {
                TextField("Note Name", text: $note.name)
                Button("OK", action: {})
                Button("Cancel", role: .cancel, action: {})
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

#Preview {
    let note = Note(content: NSAttributedString(string: "Sample note content"))
    return RichTextEditorSwiftUI(note: note)
}
