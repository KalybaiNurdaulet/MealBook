import Foundation

/// Splits TheMealDB's free-form `strInstructions` text into numbered cooking steps.
///
/// The API has no step or duration fields, only one text block, so steps are
/// derived from its lines. Times stay inside the step text.
enum CookingStepsParser {
    static func steps(from instructions: String) -> [CookingStep] {
        var lines = instructions
            .components(separatedBy: .newlines)
            .map(cleaned)
            .filter { !$0.isEmpty && !isStepHeading($0) }

        // Some recipes are a single paragraph; split those into sentences.
        if lines.count == 1, let paragraph = lines.first {
            lines = sentences(in: paragraph)
        }

        return lines.enumerated().map { CookingStep(number: $0.offset + 1, text: $0.element) }
    }

    // MARK: - Private

    /// Removes whitespace, bullets ("*", "-", "•") and numbering like "1." or "1)".
    private static func cleaned(_ line: String) -> String {
        var text = line.trimmingCharacters(in: .whitespaces)
        while let first = text.first, "*-•".contains(first) {
            text.removeFirst()
            text = text.trimmingCharacters(in: .whitespaces)
        }
        if let range = text.range(of: #"^\d+[.)]\s+"#, options: .regularExpression) {
            text.removeSubrange(range)
        }
        return text.trimmingCharacters(in: .whitespaces)
    }

    /// Lines such as "STEP 1" or "Step 2:" that only label the next line.
    private static func isStepHeading(_ line: String) -> Bool {
        line.range(of: #"^step\s*\d+:?$"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static func sentences(in paragraph: String) -> [String] {
        var result: [String] = []
        paragraph.enumerateSubstrings(in: paragraph.startIndex..., options: .bySentences) { sentence, _, _, _ in
            guard let sentence else { return }
            let trimmed = sentence.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty { result.append(trimmed) }
        }
        return result.isEmpty ? [paragraph] : result
    }
}
