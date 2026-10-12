import SwiftUI
import TrainerCore
struct AnatomyShape: Shape {
    var source: String
    var mirrored = false
    func path(in rect: CGRect) -> Path {
        let tokens = source.split(separator: " ").map(String.init)
        var index = 0; var path = Path()
        func point() -> CGPoint {
            let x = Double(tokens[index]) ?? 0, y = Double(tokens[index + 1]) ?? 0; index += 2
            return CGPoint(x: (mirrored ? 200 - x : x) * rect.width / 200, y: y * rect.height / 440)
        }
        while index < tokens.count {
            let op = tokens[index]; index += 1
            switch op {
            case "M": path.move(to: point())
            case "L": path.addLine(to: point())
            case "Q": let control = point(); let end = point(); path.addQuadCurve(to: end, control: control)
            case "Z": path.closeSubpath()
            default: return path
            }
        }
        return path
    }
}
struct AnatomyView: View {
    var view: String
    var narrow: Bool
    var heatmap: Bool
    var data: TrainerData
    var select: (Muscle) -> Void
    @State private var focused: Muscle?
    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let width = height * 200 / 440 * (narrow ? 0.88 : 1)
            ZStack {
                ForEach(Anatomy.regions(view: view)) { region in
                    regionView(region, mirrored: false)
                    if region.mirrored { regionView(region, mirrored: true).accessibilityHidden(true) }
                }
            }.frame(width: width, height: height).frame(maxWidth: .infinity)
        }.accessibilityElement(children: .contain).accessibilityLabel("\(view) muscle map")
    }
    @ViewBuilder func regionView(_ region: AnatomyRegion, mirrored: Bool) -> some View {
        let shape = AnatomyShape(source: region.path, mirrored: mirrored)
        if let muscle = region.muscle {
            let estimate = Recovery.estimate(muscle, data: data)
            shape.fill(heatmap ? Theme.recovery(estimate) : Theme.muted.opacity(0.5))
                .overlay(shape.stroke(focused == muscle ? Color.white : Color.white.opacity(0.3), lineWidth: focused == muscle ? 2 : 0.7))
                .contentShape(shape).onTapGesture { focused = muscle; select(muscle) }
                .accessibilityLabel("\(muscle.name), \(estimate.status)")
                .accessibilityAddTraits(.isButton).accessibilityAction { focused = muscle; select(muscle) }
        } else { shape.fill(Theme.muted.opacity(0.22)).overlay(shape.stroke(Theme.muted.opacity(0.4), lineWidth: 0.7)).accessibilityHidden(true) }
    }
}
