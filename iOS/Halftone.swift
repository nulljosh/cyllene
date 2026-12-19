import SwiftUI

/// A field of dots whose size follows a slow wave, with a scan line dropped out every third row. Drawn, not a picture.
/// `seed` gives each place its own wave; `ripple` (0 to 1) sends one ring out from the middle.
struct Halftone: View, Animatable {
    var seed = 0.0
    var ripple = 0.0
    var step: CGFloat = 7
    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(seed, ripple) }
        set { seed = newValue.first; ripple = newValue.second }
    }

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            var dots = Path()
            for row in 0...Int(size.height / step) {
                let scan = row % 3 == 2 ? 0.45 : 1
                for column in 0...Int(size.width / step) {
                    let shift: CGFloat = row % 2 == 0 ? 0 : step / 2
                    let x = CGFloat(column) * step + shift, y = CGFloat(row) * step
                    let d = step * CGFloat(Self.ink(Double(x / size.width), Double(y / size.height), aspect: Double(size.height / size.width), seed: seed, ripple: ripple) * scan)
                    if d > 0.6 { dots.addEllipse(in: CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d)) }
                }
            }
            context.fill(dots, with: .foreground)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// How big the dot is at a point, 0 to 1. x and y run 0 to 1 across the view.
    static func ink(_ x: Double, _ y: Double, aspect: Double, seed: Double, ripple: Double) -> Double {
        let v = y * aspect
        let wave = sin(x * 4.2 + seed * 1.7 + sin(v * 3.1 + seed)) + sin(v * 5.3 - x * 2.4 + seed * 2.3)
        var ink = max(0, wave / 2)
        if ripple > 0, ripple < 1 {
            let away = hypot(x - 0.5, (y - 0.5) * aspect) - ripple * 1.5
            ink += exp(-away * away * 60) * (1 - ripple)
        }
        return min(1, ink)
    }
}
