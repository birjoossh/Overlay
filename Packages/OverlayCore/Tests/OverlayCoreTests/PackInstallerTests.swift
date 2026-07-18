import XCTest
@testable import OverlayCore

final class PackInstallerTests: XCTestCase {
    private var tempRoot: URL!
    private var sourceDir: URL!
    private var installer: PackInstaller!

    override func setUpWithError() throws {
        try super.setUpWithError()
        let base = FileManager.default.temporaryDirectory
            .appendingPathComponent("PackInstallerTests-\(UUID().uuidString)")
        tempRoot = base.appendingPathComponent("DomainPacks")
        sourceDir = base.appendingPathComponent("Source")
        try FileManager.default.createDirectory(at: sourceDir, withIntermediateDirectories: true)
        installer = PackInstaller(domainPacksRoot: tempRoot)

        let manifest = DomainPackManifest(
            id: "test-pack", displayName: "Test Pack", description: "desc",
            category: "dialect", domainTag: "test", version: "1.0", wordCount: 1, iconSystemName: "text.bubble"
        )
        let wordList = DomainPackWordList(entries: [
            CanonicalEntry(canonical: "kaise", variants: ["kse"], frequency: 950)
        ])
        try JSONEncoder().encode(manifest).write(to: sourceDir.appendingPathComponent("manifest.json"))
        try JSONEncoder().encode(wordList).write(to: sourceDir.appendingPathComponent("words.json"))
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: sourceDir.deletingLastPathComponent())
        try super.tearDownWithError()
    }

    func testInstallCopiesFilesAndMarksActive() throws {
        XCTAssertFalse(installer.isInstalled("test-pack"))
        try installer.install(
            packID: "test-pack",
            manifestURL: sourceDir.appendingPathComponent("manifest.json"),
            wordListURL: sourceDir.appendingPathComponent("words.json")
        )
        XCTAssertTrue(installer.isInstalled("test-pack"))
        XCTAssertEqual(installer.activePackIDs(), ["test-pack"])
        XCTAssertEqual(installer.installedManifest(packID: "test-pack")?.displayName, "Test Pack")
        XCTAssertEqual(installer.installedWordList(packID: "test-pack")?.entries.first?.canonical, "kaise")
    }

    func testDeleteRemovesFilesAndActiveEntry() throws {
        try installer.install(
            packID: "test-pack",
            manifestURL: sourceDir.appendingPathComponent("manifest.json"),
            wordListURL: sourceDir.appendingPathComponent("words.json")
        )
        try installer.delete(packID: "test-pack")
        XCTAssertFalse(installer.isInstalled("test-pack"))
        XCTAssertEqual(installer.activePackIDs(), [])
    }

    func testReinstallDoesNotDuplicateActiveEntry() throws {
        let manifestURL = sourceDir.appendingPathComponent("manifest.json")
        let wordListURL = sourceDir.appendingPathComponent("words.json")
        try installer.install(packID: "test-pack", manifestURL: manifestURL, wordListURL: wordListURL)
        try installer.install(packID: "test-pack", manifestURL: manifestURL, wordListURL: wordListURL)
        XCTAssertEqual(installer.activePackIDs(), ["test-pack"])
    }

    func testInstallWithMissingSourceFilesThrows() {
        XCTAssertThrowsError(
            try installer.install(
                packID: "missing",
                manifestURL: sourceDir.appendingPathComponent("nope-manifest.json"),
                wordListURL: sourceDir.appendingPathComponent("nope-words.json")
            )
        ) { error in
            XCTAssertEqual(error as? PackInstallerError, .sourceFilesMissing)
        }
    }
}
