import AppKit
import Testing
@testable import Sofaonmac

/// Not a pass/fail test: prints how long the fan's hit testing takes per mouse move,
/// which asks every card for its picture. Run with `scripts/test.sh --filter Measure`.
@MainActor
@Suite struct Measure {
    @Test func hitTestingCostPerMouseMove() async throws {
        let box = try Sandbox()
        let m = box.model()
        let dirs = try (0..<20).map { i -> URL in
            let d = box.outside.appendingPathComponent("Ordner \(i)")
            try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
            return d
        }
        m.add(urls: dirs, move: true)
        // Quick Look has nothing for folders; give it a moment to say so
        try await Task.sleep(for: .seconds(2))
        let layout = FanLayout(count: m.items.count, sofa: CGPoint(x: 700, y: 700), bounds: CGSize(width: 1440, height: 900))
        let moves = 300
        let start = Date()
        for _ in 0..<moves { _ = layout.cards(m.items, preview: m.preview(of:)) }
        let ms = Date().timeIntervalSince(start) * 1000 / Double(moves)
        print(String(format: "MEASURE fan hit test, 20 folders: %.3f ms per mouse move", ms))
    }
}
