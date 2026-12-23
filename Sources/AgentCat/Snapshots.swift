import AgentCatCore
import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Renders contact sheets of every act, for checking the artwork without watching it live.
@MainActor
enum Snapshots {
    static func write(toFolder folder: String, acts: [(String, Act)], coat: Coat, dark: Bool, emotion: Emotion? = nil,
                      season: Season? = nil, columns: Int = 8) {
        for (index, start) in stride(from: 0, to: acts.count, by: 4).enumerated() {
            let sheet = VStack(spacing: 4) {
                ForEach(acts[start..<min(start + 4, acts.count)], id: \.0) { name, act in
                    let length = Poses.routine(for: act).reduce(0) { $0 + $1.length }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name).font(.headline).foregroundStyle(dark ? .white : .black)
                        ForEach(0..<2) { row in
                            HStack(spacing: 4) {
                                ForEach(0..<columns, id: \.self) { column in
                                    let t = length * (Double(row * columns + column) + 0.5) / Double(columns * 2)
                                    Canvas { c, _ in
                                        c.scaleBy(x: 0.85, y: 0.85)
                                        var pose = Poses.pose(for: act, at: t)
                                        if let emotion, act.canFeel { Poses.feel(&pose, emotion, 1, at: t) }
                                        if let season { SeasonView.scenery(season, c) }
                                        CatRig.draw(pose, coat: coat, season: season, at: t, in: c)
                                    }
                                    .frame(width: 187, height: 170)
                                    .border(.gray.opacity(0.35))
                                }
                            }
                        }
                    }
                }
            }
            .padding(8)
            .background(Color(white: dark ? 0.12 : 0.93))
            guard let image = ImageRenderer(content: sheet).cgImage else { continue }
            try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
                .write(to: URL(fileURLWithPath: "\(folder)/sheet\(index + 1).png"))
        }
    }

    /// Renders the animation at the top of the README: both cats, each in four states.
    static func writeGIF(to path: String) {
        // What to show, and where in its routine to start so the best bits fit in one loop
        let scenes: [(title: String, act: Act, start: Double, coat: Coat)] = [
            ("Thinking", .mood(.thinking), 4.2, .orange), ("Coding", .mood(.coding), 6.6, .tuxedo),
            ("Testing", .mood(.testing), 2, .orange), ("Needs you", .mood(.needsYou), 0.3, .tuxedo),
            ("Reading", .mood(.reading), 2.6, .tuxedo), ("Done", .mood(.done), 0, .orange),
            ("Sleeping", .mood(.sleeping), 6.4, .tuxedo), ("Bored", .idle(.box), 1.2, .orange),
        ]
        let fps = 15.0, frames = Int(6 * fps), scale: CGFloat = 0.95
        guard let file = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.gif.identifier as CFString, frames, nil)
        else { return }
        CGImageDestinationSetProperties(file, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for frame in 0..<frames {
            let t = Double(frame) / fps
            let sheet = VStack(spacing: 10) {
                ForEach(0..<2) { row in
                    HStack(spacing: 10) {
                        ForEach(0..<4) { column in
                            let scene = scenes[row * 4 + column]
                            VStack(spacing: 2) {
                                Canvas { c, _ in
                                    c.scaleBy(x: scale, y: scale)
                                    CatRig.draw(Poses.pose(for: scene.act, at: scene.start + t), coat: scene.coat, at: scene.start + t, in: c)
                                }
                                .frame(width: CatPose.canvas.width * scale, height: CatPose.canvas.height * scale)
                                Text(scene.title)
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.33, green: 0.20, blue: 0.15))
                            }
                            .padding(.vertical, 8)
                            .background(Color(red: 0.99, green: 0.96, blue: 0.91), in: .rect(cornerRadius: 14))
                        }
                    }
                }
            }
            .padding(12)
            .background(Color(red: 0.93, green: 0.87, blue: 0.79))
            guard let image = ImageRenderer(content: sheet).cgImage else { return }
            CGImageDestinationAddImage(file, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: 1 / fps]] as CFDictionary)
        }
        CGImageDestinationFinalize(file)
    }
}
