import SwiftUI
import UIKit

final class RichTextController: ObservableObject {
    weak var textView: UITextView?
    var baseFont: UIFont = .systemFont(ofSize: 18)

    @Published var isBoldActive = false
    @Published var isItalicActive = false
    @Published var isUnderlineActive = false

    func syncActiveFlags() {
        guard let tv = textView else { return }
        let range = tv.selectedRange
        let attrs: [NSAttributedString.Key: Any]
        if range.length > 0, range.location < tv.attributedText.length {
            attrs = tv.attributedText.attributes(at: range.location, effectiveRange: nil)
        } else {
            attrs = tv.typingAttributes
        }
        let font = (attrs[.font] as? UIFont) ?? baseFont
        let traits = font.fontDescriptor.symbolicTraits
        isBoldActive = traits.contains(.traitBold)
        isItalicActive = traits.contains(.traitItalic)
        let underline = (attrs[.underlineStyle] as? Int) ?? 0
        isUnderlineActive = underline != 0
    }

    func toggleBold() { toggleTrait(.traitBold) }
    func toggleItalic() { toggleTrait(.traitItalic) }

    func focus() { textView?.becomeFirstResponder() }
    func unfocus() { textView?.resignFirstResponder() }

    func toggleUnderline() {
        guard let tv = textView else { return }
        let range = tv.selectedRange
        if range.length > 0 {
            let mutable = NSMutableAttributedString(attributedString: tv.attributedText)
            var allHave = true
            mutable.enumerateAttribute(.underlineStyle, in: range, options: []) { value, _, _ in
                let s = (value as? Int) ?? 0
                if s == 0 { allHave = false }
            }
            mutable.addAttribute(.underlineStyle,
                                 value: allHave ? 0 : NSUnderlineStyle.single.rawValue,
                                 range: range)
            tv.attributedText = mutable
            tv.selectedRange = range
            tv.delegate?.textViewDidChange?(tv)
        } else {
            var typing = tv.typingAttributes
            let cur = (typing[.underlineStyle] as? Int) ?? 0
            typing[.underlineStyle] = cur == 0 ? NSUnderlineStyle.single.rawValue : 0
            tv.typingAttributes = typing
        }
        syncActiveFlags()
    }

    func insertBullet() {
        guard let tv = textView else { return }
        let range = tv.selectedRange
        let nsString = tv.attributedText.string as NSString
        let atLineStart = range.location == 0
            || (range.location > 0 && nsString.character(at: range.location - 1) == 0x0A)
        let insert = atLineStart ? "• " : "\n• "

        let mutable = NSMutableAttributedString(attributedString: tv.attributedText)
        let piece = NSAttributedString(string: insert, attributes: tv.typingAttributes)
        mutable.replaceCharacters(in: range, with: piece)
        tv.attributedText = mutable
        let cursor = range.location + (insert as NSString).length
        tv.selectedRange = NSRange(location: cursor, length: 0)
        tv.delegate?.textViewDidChange?(tv)
    }

    private func toggleTrait(_ trait: UIFontDescriptor.SymbolicTraits) {
        guard let tv = textView else { return }
        let range = tv.selectedRange

        if range.length > 0 {
            let mutable = NSMutableAttributedString(attributedString: tv.attributedText)
            var allHave = true
            mutable.enumerateAttribute(.font, in: range, options: []) { value, _, _ in
                let font = (value as? UIFont) ?? self.baseFont
                if !font.fontDescriptor.symbolicTraits.contains(trait) { allHave = false }
            }
            mutable.enumerateAttribute(.font, in: range, options: []) { value, subrange, _ in
                let font = (value as? UIFont) ?? self.baseFont
                var traits = font.fontDescriptor.symbolicTraits
                if allHave { traits.remove(trait) } else { traits.insert(trait) }
                let desc = font.fontDescriptor.withSymbolicTraits(traits) ?? font.fontDescriptor
                let newFont = UIFont(descriptor: desc, size: font.pointSize)
                mutable.addAttribute(.font, value: newFont, range: subrange)
            }
            tv.attributedText = mutable
            tv.selectedRange = range
            tv.delegate?.textViewDidChange?(tv)
        } else {
            var typing = tv.typingAttributes
            let font = (typing[.font] as? UIFont) ?? baseFont
            var traits = font.fontDescriptor.symbolicTraits
            if traits.contains(trait) { traits.remove(trait) } else { traits.insert(trait) }
            let desc = font.fontDescriptor.withSymbolicTraits(traits) ?? font.fontDescriptor
            typing[.font] = UIFont(descriptor: desc, size: font.pointSize)
            tv.typingAttributes = typing
        }
        syncActiveFlags()
    }
}

struct RichTextEditor: UIViewRepresentable {
    @Binding var attributedText: NSAttributedString
    @ObservedObject var controller: RichTextController
    let baseFont: UIFont
    let textColor: UIColor

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.delegate = context.coordinator
        tv.backgroundColor = .clear
        tv.isEditable = true
        tv.isSelectable = true
        tv.isUserInteractionEnabled = true
        tv.isScrollEnabled = true
        tv.alwaysBounceVertical = false
        tv.textContainerInset = .zero
        tv.textContainer.lineFragmentPadding = 0
        tv.font = baseFont
        tv.textColor = textColor
        tv.allowsEditingTextAttributes = true
        tv.autocapitalizationType = .sentences
        tv.attributedText = attributedText
        tv.typingAttributes = [.font: baseFont, .foregroundColor: textColor]

        controller.textView = tv
        controller.baseFont = baseFont
        DispatchQueue.main.async { controller.syncActiveFlags() }
        return tv
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        controller.textView = uiView
        controller.baseFont = baseFont
        uiView.textColor = textColor

        if uiView.attributedText != attributedText {
            let range = uiView.selectedRange
            uiView.attributedText = attributedText
            let safeLoc = min(range.location, uiView.attributedText.length)
            uiView.selectedRange = NSRange(location: safeLoc, length: 0)
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: RichTextEditor
        init(_ parent: RichTextEditor) { self.parent = parent }

        func textViewDidChange(_ textView: UITextView) {
            let snapshot = textView.attributedText ?? NSAttributedString()
            DispatchQueue.main.async { [parent] in
                parent.attributedText = snapshot
                parent.controller.syncActiveFlags()
            }
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            DispatchQueue.main.async { [parent] in
                parent.controller.syncActiveFlags()
            }
        }
    }
}

// MARK: - Markdown roundtrip

enum RichTextMarkdown {
    static func attributed(from markdown: String, baseFont: UIFont, textColor: UIColor) -> NSAttributedString {
        let opts = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        guard let parsed = try? AttributedString(markdown: markdown, options: opts) else {
            return NSAttributedString(string: markdown, attributes: [
                .font: baseFont, .foregroundColor: textColor
            ])
        }
        let result = NSMutableAttributedString()
        for run in parsed.runs {
            var traits: UIFontDescriptor.SymbolicTraits = []
            if let intent = run.inlinePresentationIntent {
                if intent.contains(.stronglyEmphasized) { traits.insert(.traitBold) }
                if intent.contains(.emphasized) { traits.insert(.traitItalic) }
            }
            var font = baseFont
            if !traits.isEmpty,
               let desc = baseFont.fontDescriptor.withSymbolicTraits(traits) {
                font = UIFont(descriptor: desc, size: baseFont.pointSize)
            }
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: textColor
            ]
            let text = String(parsed[run.range].characters)
            result.append(NSAttributedString(string: text, attributes: attrs))
        }
        return result
    }

    static func markdown(from attributed: NSAttributedString, baseFont: UIFont) -> String {
        var result = ""
        let full = NSRange(location: 0, length: attributed.length)
        attributed.enumerateAttributes(in: full, options: []) { attrs, range, _ in
            let text = (attributed.string as NSString).substring(with: range)
            let font = (attrs[.font] as? UIFont) ?? baseFont
            let traits = font.fontDescriptor.symbolicTraits
            let bold = traits.contains(.traitBold)
            let italic = traits.contains(.traitItalic)

            var chunk = text
            if italic { chunk = "_\(chunk)_" }
            if bold { chunk = "**\(chunk)**" }
            result += chunk
        }
        return result
    }
}

enum EditorFonts {
    static func serifBody(size: CGFloat = 18) -> UIFont {
        if let desc = UIFontDescriptor
            .preferredFontDescriptor(withTextStyle: .body)
            .withDesign(.serif) {
            return UIFont(descriptor: desc, size: size)
        }
        return UIFont(name: "Georgia", size: size) ?? .systemFont(ofSize: size)
    }
}
