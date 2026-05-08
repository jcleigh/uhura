import SwiftUI

struct WaveformView: View {
    let samples: [Float]
    var barCount: Int = 32
    var minHeight: CGFloat = 2

    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .center, spacing: 2) {
                ForEach(0..<barCount, id: \.self) { i in
                    let value = sampleAt(i)
                    Capsule()
                        .fill(.white.opacity(0.85))
                        .frame(width: max(2, (geo.size.width - CGFloat(barCount - 1) * 2) / CGFloat(barCount)),
                               height: max(minHeight, CGFloat(value) * geo.size.height))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }

    private func sampleAt(_ index: Int) -> Float {
        guard !samples.isEmpty else { return 0 }
        let start = max(0, samples.count - barCount)
        let normalizedIndex = start + index
        guard normalizedIndex < samples.count else { return 0 }
        let raw = samples[normalizedIndex]
        return min(max(raw * 1.6, 0.02), 1.0)
    }
}

#Preview {
    WaveformView(samples: (0..<32).map { _ in Float.random(in: 0.1...0.9) })
        .frame(width: 240, height: 40)
        .padding()
        .background(.black)
}
