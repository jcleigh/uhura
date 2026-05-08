import SwiftUI

struct MenuBarIcon: View {
    @Bindable var engine: DictationEngine

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image("MenuBarIcon")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
                .foregroundStyle(tint)

            if badge != nil {
                Image(systemName: badge!)
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(1)
                    .background(badgeColor, in: Circle())
                    .offset(x: 3, y: 3)
            }
        }
    }

    private var tint: Color {
        switch engine.state {
        case .recording, .finalizing: .primary
        case .failed: .orange
        default: .primary
        }
    }

    // Small overlay badge for transient states so the base icon shape stays recognisable.
    private var badge: String? {
        switch engine.state {
        case .recording: "record.circle.fill"
        case .finalizing: "ellipsis"
        case .loadingModel: "arrow.down"
        case .failed: "exclamationmark"
        default: nil
        }
    }

    private var badgeColor: Color {
        switch engine.state {
        case .recording: .red
        case .finalizing: .yellow
        case .loadingModel: .blue
        case .failed: .orange
        default: .clear
        }
    }
}
