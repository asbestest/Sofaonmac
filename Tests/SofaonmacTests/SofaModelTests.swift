import AppKit
import Testing
@testable import Sofaonmac

/// A sofa in a throwaway folder, with its own "desktop", so nothing touches the real one.
@MainActor
final class Sandbox {
    let root: URL
    let folder: URL
    let desktop: URL
    let outside: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("sofa-test-\(UUID().uuidString)")
        folder = root.appendingPathComponent("Sofaonmac/Auf dem Sofa")
        desktop = root.appendingPathComponent("Desktop")
        outside = root.appendingPathComponent("Documents")
        for d in [folder, desktop, outside] {
            try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        }
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    func model() -> SofaModel { SofaModel(folder: folder, desktop: desktop, watch: false) }

    @discardableResult
    func file(_ name: String, in dir: URL? = nil, text: String = "hello") throws -> URL {
        let url = (dir ?? outside).appendingPathComponent(name)
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }
    func read(_ url: URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }
}

@MainActor
@Suite struct ThrowingAndPuttingBack {
    @Test func moveLandsOnSofaAndRemembersWhereFrom() throws {
        let box = try Sandbox()
        let m = box.model()
        let src = try box.file("Brief.txt")
        #expect(m.add(urls: [src], move: true) == 1)
        #expect(!box.exists(src))
        #expect(m.items.count == 1)
        #expect(m.items[0].originalPath == src.path)
        #expect(box.read(m.url(of: m.items[0])) == "hello")
    }

    @Test func copyLeavesTheOriginal() throws {
        let box = try Sandbox()
        let m = box.model()
        let src = try box.file("Foto.txt")
        #expect(m.add(urls: [src], move: false) == 1)
        #expect(box.exists(src))
        #expect(box.exists(m.url(of: m.items[0])))
    }

    @Test func putBackRestoresTheOriginalPlace() throws {
        let box = try Sandbox()
        let m = box.model()
        let src = try box.file("Liste.txt", text: "Milch")
        m.add(urls: [src], move: true)
        m.putBack(m.items[0])
        #expect(m.items.isEmpty)
        #expect(box.read(src) == "Milch")
    }

    @Test func putBackNeverOverwritesWhatIsThereNow() throws {
        let box = try Sandbox()
        let m = box.model()
        let src = try box.file("Notiz.txt", text: "alt")
        m.add(urls: [src], move: true)
        try box.file("Notiz.txt", text: "neu")   // something new took the old name meanwhile
        m.putBack(m.items[0])
        #expect(box.read(src) == "neu")
        #expect(box.read(box.outside.appendingPathComponent("Notiz 2.txt")) == "alt")
    }

    @Test func putBackGoesToTheDesktopWhenTheFolderIsGone() throws {
        let box = try Sandbox()
        let m = box.model()
        let dir = box.outside.appendingPathComponent("Projekt")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let src = try box.file("Plan.txt", in: dir)
        m.add(urls: [src], move: true)
        try FileManager.default.removeItem(at: dir)
        m.putBack(m.items[0])
        #expect(m.items.isEmpty)
        #expect(box.exists(box.desktop.appendingPathComponent("Plan.txt")))
    }

    @Test func putBackAllEmptiesTheSofa() throws {
        let box = try Sandbox()
        let m = box.model()
        let files = try (1...5).map { try box.file("f\($0).txt") }
        #expect(m.add(urls: files, move: true) == 5)
        m.putBackAll()
        #expect(m.items.isEmpty)
        #expect(files.allSatisfy(box.exists))
    }

    @Test func sameNameTwiceGetsANumber() throws {
        let box = try Sandbox()
        let m = box.model()
        let a = try box.file("Bild.png", text: "a")
        let b = try box.file("Bild.png", in: box.desktop, text: "b")
        m.add(urls: [a, b], move: true)
        #expect(Set(m.items.map(\.fileName)) == ["Bild.png", "Bild 2.png"])
        let c = try box.file("README", text: "c")
        let d = try box.file("README", in: box.desktop, text: "d")
        m.add(urls: [c, d], move: true)
        #expect(m.items.contains { $0.fileName == "README 2" })
    }

    @Test func somethingAlreadyOnTheSofaIsNotTakenAgain() throws {
        let box = try Sandbox()
        let m = box.model()
        m.add(urls: [try box.file("x.txt")], move: true)
        #expect(m.add(urls: [m.url(of: m.items[0])], move: true) == 0)
        #expect(m.items.count == 1)
    }

    @Test func theSofaFolderAndWhatHoldsItCantGoOnTheSofa() throws {
        let box = try Sandbox()
        let m = box.model()
        let parent = box.folder.deletingLastPathComponent()
        #expect(m.add(urls: [parent], move: true) == 0)
        #expect(m.add(urls: [box.root], move: false) == 0)
        #expect(box.exists(box.folder))
        #expect(m.items.isEmpty)
        // copying a folder into its own subfolder would otherwise leave an endless nest of copies behind
        #expect(try FileManager.default.contentsOfDirectory(atPath: box.folder.path).isEmpty)
    }

    @Test func missingSourceFailsWithoutLandingAnything() throws {
        let box = try Sandbox()
        let m = box.model()
        #expect(m.add(urls: [box.outside.appendingPathComponent("gibtsnicht.txt")], move: true) == 0)
        #expect(m.items.isEmpty)
    }

    @Test func dataBecomesAFileFromTheDesktop() throws {
        let box = try Sandbox()
        let m = box.model()
        #expect(m.add(data: Data("Text".utf8), named: "Notiz.txt"))
        #expect(m.items[0].originalPath == box.desktop.appendingPathComponent("Notiz.txt").path)
        #expect(box.read(m.url(of: m.items[0])) == "Text")
    }
}

@MainActor
@Suite struct Bookkeeping {
    @Test func theListSurvivesARestart() throws {
        let box = try Sandbox()
        let src = try box.file("Rechnung.pdf")
        do {
            let m = box.model()
            m.add(urls: [src], move: true)
        }
        let again = box.model()
        #expect(again.items.count == 1)
        #expect(again.items[0].originalPath == src.path)
    }

    @Test func aBrokenListIsKeptAndTheFilesStay() throws {
        let box = try Sandbox()
        let src = try box.file("Wichtig.txt")
        let first = box.model()
        first.add(urls: [src], move: true)
        let manifest = first.manifest
        try Data("{ kaputt".utf8).write(to: manifest)

        let m = box.model()
        // the file is still on the sofa (now "from the desktop") …
        #expect(m.items.map(\.fileName) == ["Wichtig.txt"])
        // … and the broken list was kept, so the original place isn't lost for good
        let backup = manifest.appendingPathExtension("broken")
        #expect(box.read(backup) == "{ kaputt")
        // the new list is valid again
        let data = try Data(contentsOf: manifest)
        #expect(try JSONDecoder().decode([SofaItem].self, from: data).count == 1)
    }

    @Test func syncFollowsTheFolder() throws {
        let box = try Sandbox()
        let m = box.model()
        m.add(urls: [try box.file("a.txt"), try box.file("b.txt")], move: true)
        try FileManager.default.removeItem(at: box.folder.appendingPathComponent("a.txt"))
        try box.file("von Hand.txt", in: box.folder)
        try box.file(".DS_Store", in: box.folder)
        m.sync()
        #expect(Set(m.items.map(\.fileName)) == ["b.txt", "von Hand.txt"])
    }

    @Test func olderOffsetsStillWork() {
        let old = SofaItem(id: UUID(), fileName: "x", originalPath: "/x", addedAt: Date(), tilt: 0, offset: 21)
        #expect(old.spread == 0.5)
        let new = SofaItem(id: UUID(), fileName: "x", originalPath: "/x", addedAt: Date(), tilt: 0, offset: -0.4)
        #expect(new.spread == -0.4)
    }

    @Test func countText() throws {
        let box = try Sandbox()
        let m = box.model()
        #expect(m.countText == L("empty"))
        m.add(urls: [try box.file("1.txt"), try box.file("2.txt")], move: true)
        #expect(m.countText == String(format: L("%d things on it"), 2))
    }
}

@Suite struct Fan {
    let screen = CGSize(width: 1440, height: 900)

    @Test(arguments: [1, 2, 5, 9, 10, 40, 300])
    func cardsStayOnScreenAndInsideTheirArc(count: Int) {
        let items = (0..<count).map { SofaItem.new(fileName: "\($0)", originalPath: "/\($0)") }
        let preview = Preview(image: NSImage(size: NSSize(width: 100, height: 100)), isThumbnail: false)
        let layout = FanLayout(count: count, sofa: CGPoint(x: 1300, y: 700), bounds: screen)
        let cards = layout.cards(items, preview: { _ in preview })
        #expect(cards.count == count)
        for c in cards {
            #expect(c.center.x > 0 && c.center.x < screen.width)
            #expect(c.center.y > 0 && c.center.y < screen.height)
            #expect(c.contains(c.center, hovered: false))
        }
        // the whole hand spans at most ~75°
        #expect(layout.step * CGFloat(max(count - 1, 0)) <= 1.31)
    }
}
