import SwiftUI
import AppKit

@main struct Preview {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        let output = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        func render<V: View>(_ content: V, _ w: CGFloat, _ h: CGFloat, _ file: String, scale: CGFloat = 1) throws {
            let renderer = ImageRenderer(content: content.frame(width: w, height: h)
                .environment(\.locale, Locale(identifier: "zh_CN")).environment(\.colorScheme, .light))
            renderer.scale = scale
            renderer.isOpaque = true
            guard let cg = renderer.cgImage else { fatalError("Render failed") }
            let image = NSBitmapImageRep(cgImage: cg)
            try image.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(file))
        }
        func panel<V: View>(_ content: V, height: CGFloat, file: String) throws {
            let host = NSHostingView(rootView: content.frame(width: 393, height: height)
                .background(Color.paper).foregroundStyle(Color.ink).tint(.pine)
                .environment(\.locale, Locale(identifier: "zh_CN")).environment(\.colorScheme, .light))
            host.frame = CGRect(x: 0, y: 0, width: 393, height: height)
            host.layoutSubtreeIfNeeded()
            guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
            host.cacheDisplay(in: host.bounds, to: rep)
            try rep.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(file))
        }
        let logo = ZStack {
            LinearGradient(colors: [Color(hex: 0x258166), Color(hex: 0x0A4137)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Emblem().foregroundStyle(Color(hex: 0xFFF4D9)).frame(width: 745).offset(x: -12, y: 10)
        }
        try render(logo, 1024, 1024, "Assets/Images.xcassets/AppIcon.appiconset/Knight.png")
        let suite = "preview." + UUID().uuidString
        let store = UserDefaults(suiteName: suite)!
        defer { store.removePersistentDomain(forName: suite) }
        let home = Lobby(storage: store)
        try render(home, 393, 759, "Previews/Home.png", scale: 2)
        try render(home, 320, 548, ".build/mini-home.png")
        try render(home, 748, 340, ".build/land-home.png")
        try render(home, 820, 1128, ".build/pad-home.png")
        try render(home, 1133, 768, "Previews/Landscape.png")
        let match = Match(storage: store)
        let root = TableView(game: match)
        try render(root, 393, 759, "Previews/iPhone.png", scale: 2)
        try render(root, 375, 647, ".build/small.png")
        try render(root, 320, 548, ".build/mini.png")
        try render(root, 748, 340, ".build/land.png")
        try panel(Setup(game: match), height: 665, file: "Previews/Practice.png")
        try panel(Preferences(), height: 610, file: ".build/preferences.png")
        match.new(Options(solo: false))
        for uci in ["e2e4","e7e5","g1f3","b8c6","f1c4","f8c5","e1g1","d7d6","d2d4","c5d4","f3d4","c6d4"] {
            let move = Move(uci)
            match.move(from: move.from, to: move.to)
        }
        try panel(Scoresheet(game: match), height: 730, file: ".build/history.png")
        match.tap(2)
        try render(root, 820, 1128, "Previews/iPad.png")
        try render(root, 1133, 768, "Previews/iPad-Landscape.png")
        try render(root, 393, 759, ".build/moves.png")
        let red = Match(variant:.xiangqi, storage:store)
        let xiangqi = TableView(game:red)
        try render(xiangqi,393,759,".build/red.png")
        try render(xiangqi,320,548,".build/red-mini.png")
        red.new(Options(solo:false))
        for text in ["h2e2","h9g7","h0g2","i9h9"] {
            let m = Move(text,variant:.xiangqi)
            red.move(from:m.from,to:m.to)
        }
        red.tap(8)
        try render(xiangqi,393,759,"Previews/Xiangqi.png",scale:2)
        try render(xiangqi,1133,768,".build/red-pad.png")
        try panel(Scoresheet(game:red),height:730,file:".build/red-history.png")
        let black = Match(variant:.gomoku,storage:store)
        try panel(Setup(game:black),height:665,file:".build/gomoku-setup.png")
        black.new(Options(solo:false))
        for text in ["h8","i8","g7","g9","i9","j10","i7","i6","g8","f8","h7","f7","j7","k7","f6","e5"] {
            black.tap(Gomoku.index(text)!)
        }
        try render(TableView(game:black),393,759,"Previews/Gomoku.png",scale:2)
        try render(Lobby(storage: store),393,759,".build/progress.png")
    }
}
