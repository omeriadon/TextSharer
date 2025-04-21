//
//  Text Formatting.swift
//  TextSharer
//
//  Created by Adon Omeri on 20/4/2025.
//

import Foundation
import SwiftUI

// Fonts with adjusted sizes
let bodyFont = UIFont.systemFont(ofSize: 16)
let headerFont = UIFont.boldSystemFont(ofSize: 28)
let subtitleFont = UIFont.boldSystemFont(ofSize: 20)
let monoFont = UIFont.monospacedSystemFont(ofSize: 20, weight: .regular)
let newYorkFont = UIFont(descriptor: UIFontDescriptor.preferredFontDescriptor(withTextStyle: .body).withDesign(.serif)!, size: 16)

// Font attributes
@MainActor let bodyAttributes: [NSAttributedString.Key: Any] = [
    .font: bodyFont
]

@MainActor let headerAttributes: [NSAttributedString.Key: Any] = [
    .font: headerFont
]

@MainActor let subtitleAttributes: [NSAttributedString.Key: Any] = [
    .font: subtitleFont
]

@MainActor let monoAttributes: [NSAttributedString.Key: Any] = [
    .font: monoFont,
    .paragraphStyle: {
        let style = NSMutableParagraphStyle()
        style.paragraphSpacing = 4
        style.paragraphSpacingBefore = 4
        return style
    }()
]


@MainActor let newYorkAttributes: [NSAttributedString.Key: Any] = [
    .font: newYorkFont
]

// Separate color attributes
func colorAttributes(for textColor: TextColor, in colorScheme: ColorScheme) -> [NSAttributedString.Key: Any] {
    [.foregroundColor: textColor.dynamicColor(for: colorScheme)]
}

// Add a function to merge attributes
func mergeAttributes(_ existing: [NSAttributedString.Key: Any], with new: [NSAttributedString.Key: Any]) -> [NSAttributedString.Key: Any] {
    var result = existing
    for (key, value) in new {
        result[key] = value
    }
    return result
}

// Add background color attribute builder
func monoBackgroundAttributes(for colorScheme: ColorScheme) -> [NSAttributedString.Key: Any] {
    [.backgroundColor: UIColor.gray]
}

enum TextColor: String, CaseIterable {
    case primary
    case secondary
    case red
    case blue
    case green
    case purple
    case orange
    case yellow
    case brown
    
    var color: Color {
        switch self {
            case .primary:
                return .primary
            case .secondary:
                return .secondary
            case .red:
                return .red
            case .blue:
                return .blue
            case .green:
                return .green
            case .purple:
                return .purple
            case .orange:
                return .orange
            case .yellow:
                return .yellow
            case .brown:
                return .brown
        }
    }
    
    func dynamicColor(for colorScheme: ColorScheme) -> UIColor {
        switch self {
        case .primary:
            return colorScheme == .dark ? .white : .black
        case .secondary:
            return colorScheme == .dark ? .lightGray : .darkGray
        case .red:
            return .red
        case .blue:
            return .blue
        case .green:
            return .green
        case .purple:
            return .purple
        case .orange:
            return .orange
        case .yellow:
            return .yellow
        case .brown:
            return .brown
        }
    }
}

extension NSRange {
    func enumerate(_ block: (Int) -> Void) {
        for i in 0..<self.length {
            block(self.location + i)
        }
    }
}
