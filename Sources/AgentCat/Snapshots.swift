import AppKit
import SwiftUI

/// Renders contact sheets of every act, for checking the artwork without watching it live.
@MainActor
enum Snapshots {
    static func write(toFolder folder: String, acts: [(String, Act)], coat: Coat, dark: Bool, columns: Int = 8) {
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
                                        CatRig.draw(Poses.pose(for: act, at: t), coat: coat, at: t, in: c)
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
}
