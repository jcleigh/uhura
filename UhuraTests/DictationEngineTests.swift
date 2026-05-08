import XCTest
@testable import Uhura

final class DictationEngineTests: XCTestCase {

    // MARK: - cleanWhisperText

    func testCleanPassthrough() {
        let input = "The quick brown fox jumps over the lazy dog."
        XCTAssertEqual(DictationEngine.cleanWhisperText(input), input)
    }

    func testCleanEmptyString() {
        XCTAssertEqual(DictationEngine.cleanWhisperText(""), "")
    }

    func testCleanBlankAudio() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[BLANK_AUDIO]"), "")
    }

    func testCleanSilence() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[silence]"), "")
    }

    func testCleanMusic() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[Music]"), "")
    }

    func testCleanMusicPlaying() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[MUSIC PLAYING]"), "")
    }

    func testCleanApplause() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[Applause]"), "")
    }

    func testCleanLaughter() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[Laughter]"), "")
    }

    func testCleanNoise() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[noise]"), "")
    }

    func testCleanInaudible() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[inaudible]"), "")
    }

    func testCleanArtifactCaseInsensitive() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[LAUGHTER]"), "")
        XCTAssertEqual(DictationEngine.cleanWhisperText("[SILENCE]"), "")
    }

    func testCleanArtifactAtStart() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[BLANK_AUDIO] Hello world."), "Hello world.")
    }

    func testCleanArtifactAtEnd() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("Hello world. [Music]"), "Hello world.")
    }

    func testCleanArtifactInMiddleCollapsesWhitespace() {
        // Removing a mid-sentence artifact must not leave a double-space.
        XCTAssertEqual(DictationEngine.cleanWhisperText("Hello [Laughter] world."), "Hello world.")
    }

    func testCleanMultipleArtifacts() {
        let input = "[BLANK_AUDIO] Hello [Applause] beautiful [Music] world."
        XCTAssertEqual(DictationEngine.cleanWhisperText(input), "Hello beautiful world.")
    }

    func testCleanOnlyArtifacts() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("[BLANK_AUDIO] [Music] [Laughter]"), "")
    }

    func testCleanTrimsLeadingAndTrailingWhitespace() {
        XCTAssertEqual(DictationEngine.cleanWhisperText("  Hello world.  "), "Hello world.")
    }

    func testCleanPreservesInternalPunctuation() {
        let input = "Wait — are you sure? Yes, I'm sure!"
        XCTAssertEqual(DictationEngine.cleanWhisperText(input), input)
    }
}
