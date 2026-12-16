import AgentCatCore
import AppKit
import SwiftUI

/// Renders every act to one contact sheet, for checking the artwork without watching it live.
@MainActor
enum Snapshots {
    static func write(to path: String, acts: [(String, Act)], times: [Double] = [0.6, 1.5, 2.4, 3.3], dark: Bool = false) {
        let sheet = VStack(spacing: 6) {
            ForEach(acts, id: \.0) { name, act in
                HStack(spacing: 6) {
                    Text(name).font(.headline).foregroundStyle(dark ? .white : .black).frame(width: 90)
                    ForEach(times, id: \.self) { t in
                        Canvas { c, _ in CatRig.draw(Poses.pose(for: act, at: t), at: t, in: c) }
                            .frame(width: CatPose.canvas.width, height: CatPose.canvas.height)
                            .border(.gray.opacity(0.3))
                    }
                }
            }
        }
        .padding(10)
        .background(dark ? Color(white: 0.13) : Color(white: 0.93))
        let renderer = ImageRenderer(content: sheet)
        renderer.scale = 1.5
        guard let image = renderer.cgImage else { return }
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
