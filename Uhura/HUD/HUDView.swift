import SwiftUI

struct HUDView: View {
    @Bindable var engine: DictationEngine
    let energySamples: [Float]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: indicatorSymbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(indicatorColor)
                    .symbolEffect(.pulse, options: .repeating, isActive: indicatorPulses)

                WaveformView(samples: energySamples)
                    .frame(height: 28)
            }

            if !displayText.isEmpty {
                Text(displayText)
                    .font(.system(size: 13, weight: .regular, design: .default))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(placeholderText)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .frame(width: 360)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.black.opacity(0.78))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 0.5)
        )
        .shadow(radius: 16, y: 6)
        .padding(8)
    }

    private var indicatorSymbol: String {
        switch engine.state {
        case .recording: "mic.fill"
        case .finalizing: "waveform"
        case .loadingModel: "arrow.down.circle"
        case .failed: "exclamationmark.triangle.fill"
        default: "mic"
        }
    }

    private var indicatorColor: Color {
        switch engine.state {
        case .recording: .red
        case .finalizing: .yellow
        case .failed: .orange
        default: .white
        }
    }

    private var indicatorPulses: Bool {
        if case .recording = engine.state { return true }
        return false
    }

    private var displayText: String { engine.partialText }

    private var placeholderText: String {
        switch engine.state {
        case .loadingModel(let p):
            return p > 0 ? "Downloading model… \(Int(p * 100))%" : "Loading model…"
        case .recording: return "Listening…"
        case .finalizing: return "Transcribing…"
        case .failed(let msg): return msg
        default: return "Ready"
        }
    }
}
