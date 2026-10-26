//
//  DictationTests.swift
//  GhosttyTests
//
//  Omnity: the speech model is not loaded at launch (Lincoln, 2026-10-26).
//
import Testing
import Foundation
@testable import Ghostty

struct DictationTests {
    /// install() runs at launch; the model loads on the first right-Option hold, never from install().
    @Test func installDoesNotLoadModel() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/Features/Dictation/Dictation.swift")
        let text = try String(contentsOf: file, encoding: .utf8)
        let start = try #require(text.range(of: "func install()"))
        let end = try #require(text.range(of: "private func handle", range: start.upperBound..<text.endIndex))
        #expect(!text[start.upperBound..<end.lowerBound].contains("model()"))
    }

    @Test func startsIdle() {
        #expect(Dictation.shared.phase == .idle)
    }
}
