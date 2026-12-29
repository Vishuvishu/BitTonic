import SwiftUI
import BitTonicCore

struct HUDMeterView: View {
    let kind: MeterKind
    let value: Double
    let supported: Bool

    private var symbolName: String {
        if !supported {
            return "display.trianglebadge.exclamationmark"
        }
        switch kind {
        case .brightness:
            return value > 0.5 ? "sun.max.fill" : "sun.min.fill"
        case .volume:
            if value <= 0.001 { return "speaker.slash.fill" }
            if value < 0.33 { return "speaker.wave.1.fill" }
            if value < 0.66 { return "speaker.wave.2.fill" }
            return "speaker.wave.3.fill"
        }
    }

    private var title: String {
        switch kind {
        case .brightness: return "Brightness"
        case .volume: return "Volume"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbolName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(supported ? Color.primary : Color.orange)
                .frame(width: 22)

            if supported {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(title)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int((value * 100).rounded()))%")
                            .font(.caption2.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.14))
                            Capsule()
                                .fill(kind == .brightness ? Color.yellow : Color.accentColor)
                                .frame(width: max(4, geo.size.width * min(max(value, 0), 1)))
                        }
                    }
                    .frame(height: 6)
                }
            } else {
                Text("External display brightness not supported")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
