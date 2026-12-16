import SwiftUI

struct Glass: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.material = .hudWindow
        view.state = .active
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

extension View {
    func glass(_ radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(.black.opacity(0.38)).background(Glass()).clipShape(shape)
            .overlay(shape.strokeBorder(.white.opacity(0.13)))
            .foregroundStyle(.white).buttonStyle(.plain).preferredColorScheme(.dark)
    }
}

private struct IconStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct Icon: View {
    let symbol: String
    let label: String
    var size: CGFloat = 30
    var fill = 0.075
    var turn = 0.0
    var action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size * 0.4, weight: .semibold))
                .rotationEffect(.degrees(turn))
                .frame(width: size, height: size)
                .background(.white.opacity(hover ? 0.2 : fill), in: Circle())
        }.buttonStyle(IconStyle()).onHover { hover = $0 }.help(label).accessibilityLabel(label)
    }
}

private extension Model {
    func selectMusic(_ selected: Bool, reduceMotion: Bool) {
        let animate = expanded && !settings && !reduceMotion && NSApp.currentEvent?.type == .leftMouseUp
        let slide = Animation.timingCurve(0.32, 0.72, 0, 1, duration: 0.23)
        withAnimation(animate ? slide : nil) {
            music = selected
        }
    }
}

// The window's current height drives every position, so the timer and the panel stay one object
// while it unfolds, and an interrupted animation reverses from wherever it got to.
struct TimerView: View {
    @ObservedObject var m: Model
    @ObservedObject var player: Spotify
    @State private var confirm = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static func width(_ m: Model) -> CGFloat {
        189 + (m.spotify.connected ? 29 : 0) + extraDigit(m)
    }

    private static func extraDigit(_ m: Model) -> CGFloat { m.seconds >= 6000 ? 10 : 0 }

    var body: some View {
        GeometryReader { geo in
            let range = Placement.open.height - Placement.pillHeight
            let p = max(0, min(1, (geo.size.height - Placement.pillHeight) / range))
            let folded = max(0, 1 - p / 0.35)
            let unfolded = max(0, (p - 0.45) / 0.55)
            let width = Self.width(m)
            let mix = { (from: CGFloat, to: CGFloat) in from + (to - from) * p }
            let controls = width - (player.connected ? 88 : 60)
            let clock = m.settings ? 1 - unfolded : 1

            ZStack(alignment: .topLeading) {
                panel
                    .frame(width: Placement.open.width, height: Placement.open.height, alignment: .top)
                    .offset(x: (geo.size.width - Placement.open.width) / 2)
                    .opacity(unfolded)
                    .allowsHitTesting(m.expanded)
                    .disabled(!m.expanded)
                    .accessibilityHidden(!m.expanded)

                Button { m.expand(!m.expanded) } label: {
                    Color.clear.frame(width: mix(controls, 180), height: mix(Placement.pillHeight, 46))
                        .contentShape(Rectangle())
                }
                .help("Drag to move · Click to expand or collapse")
                .accessibilityLabel("\(m.label), \(m.seconds / 60) minutes \(m.seconds % 60) seconds left")
                .offset(x: mix(0, 16), y: mix(0, 59))
                .disabled(m.settings)

                Group {
                    Image(systemName: m.session.onBreak ? "cup.and.saucer.fill" : "timer")
                        .font(.system(size: 13)).opacity(0.75)
                        .position(x: mix(22, 34), y: mix(19, 30))
                    Text(String(format: "%02d:%02d", m.seconds / 60, m.seconds % 60))
                        .font(.system(size: mix(16, 46), weight: .semibold).monospacedDigit())
                        .fixedSize()
                        .frame(width: 0, height: 0, alignment: .leading)
                        .offset(x: mix(37, 16), y: mix(19, 82))
                        .opacity(clock)
                    HStack(spacing: 3) {
                        ForEach(1...4, id: \.self) { i in
                            meter(i, idle: 0.28).frame(width: i == m.session.round ? 12 : 5, height: 5)
                        }
                    }
                    .offset(x: 90 + Self.extraDigit(m), y: 16.5)
                    .opacity(folded)
                }
                .foregroundStyle(m.color).allowsHitTesting(false).accessibilityHidden(true)

                if player.connected {
                    Button {
                        m.selectMusic(true, reduceMotion: reduceMotion)
                        m.expand(true)
                    } label: { Artwork(player: player, size: 24) }
                    .help("Show Spotify").accessibilityLabel("Show Spotify")
                    .position(x: width - 74, y: 19)
                    .opacity(folded).allowsHitTesting(!m.expanded).accessibilityHidden(m.expanded)
                }
                Icon(symbol: m.active ? "pause.fill" : "play.fill", label: m.action,
                     size: mix(28, 36), fill: mix(0, 0.075), action: m.toggle)
                    .position(x: mix(width - 45, 226), y: mix(19, 82))
                    .opacity(clock).disabled(m.settings).accessibilityHidden(m.settings)
                Icon(symbol: "chevron.down", label: m.expanded ? "Collapse" : "Expand",
                     size: 28, fill: mix(0, 0.075), turn: 180 * p) { m.expand(!m.expanded) }
                    .position(x: mix(width - 17, 322), y: mix(19, 30))
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .font(.system(size: 12))
            // At exactly half the height, the clip ignores clicks along the pill's center line.
            .glass(mix(18.7, 27))
            .animation(.easeOut(duration: 0.15), value: m.settings)
        }
    }

    private func meter(_ i: Int, idle: Double) -> some View {
        GeometryReader { geo in
            let progress = i <= m.session.finished ? 1.0 : (i == m.session.round ? 1 - Double(m.seconds) / Double(m.session.duration) : 0)
            Rectangle().fill(.white.opacity(idle)).overlay(alignment: .leading) {
                Rectangle().fill(m.color).frame(width: geo.size.width * progress)
            }.clipShape(Capsule())
        }
    }

    private var panel: some View {
        VStack(spacing: 0) {
            HStack {
                Button { m.settings.toggle() } label: {
                    Text("\(m.label) · Round \(m.session.round) of 4")
                        .padding(.leading, 31).padding(.trailing, 12).frame(height: 28)
                        .background(.white.opacity(0.08), in: Capsule())
                }.help("Choose durations")
                Spacer()
                if m.session.onBreak {
                    Button("Skip break") { m.session.next() }
                }
                Icon(symbol: m.settings ? "xmark" : "gearshape.fill", label: m.settings ? "Close settings" : "Settings", size: 28) {
                    m.settings.toggle()
                }
            }.padding(.trailing, 36) // The arrow sits in this gap.
            if m.settings {
                Options(m: m, player: player).padding(.top, 16)
            } else {
                stop.frame(maxWidth: .infinity, alignment: .trailing).padding(.top, 20)
                details.padding(.top, 12)
            }
        }.padding(16)
    }

    private var stop: some View {
        Button {
            if confirm {
                m.session.reset(focus: m.session.focus, rest: m.session.rest)
                confirm = false
            } else { confirm = true }
        } label: {
            Label(confirm ? "Reset?" : "Stop", systemImage: "stop.fill")
                .frame(width: 84, height: 36).background(.white.opacity(0.08), in: Capsule())
        }.help("Reset all four rounds")
        .task(id: confirm) {
            if confirm {
                try? await Task.sleep(for: .seconds(3))
                if !Task.isCancelled { confirm = false }
            }
        }
    }

    private var details: some View {
        VStack(spacing: 12) {
            VStack(spacing: 7) {
                HStack {
                    Text("\(m.session.finished) of 4 done")
                    Spacer()
                    if let date = m.session.deadline {
                        Text("\(m.session.onBreak ? "Break ends" : "Break") at \(date.formatted(date: .omitted, time: .shortened))")
                    } else {
                        Text(m.seconds == m.session.duration ? "\(m.session.focus) min focus · \(m.session.rest) min break" : "Paused")
                    }
                }.foregroundStyle(.white.opacity(0.66))
                HStack(spacing: 4) {
                    ForEach(1...4, id: \.self) { meter($0, idle: 0.09) }
                }.frame(height: 7)
            }
            if player.running {
                HStack(spacing: 2) {
                    tab("Tasks", false)
                    tab("Music", true)
                }
                .background {
                    GeometryReader { geo in
                        let width = (geo.size.width - 2) / 2
                        Capsule().fill(.white.opacity(0.14))
                            .frame(width: width)
                            .offset(x: m.music ? width + 2 : 0)
                    }
                }
                .padding(3).background(.black.opacity(0.18), in: Capsule())
            } else {
                Text("Tasks").fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .leading)
            }
            let showMusic = m.music && player.running
            ZStack {
                Tasks(m: m)
                    .panelPage(active: !showMusic)
                if player.running {
                    Music(player: player)
                        .panelPage(active: showMusic)
                }
            }
            .background(.black.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    func tab(_ title: String, _ isMusic: Bool) -> some View {
        let selected = m.music == isMusic
        return Button {
            m.selectMusic(isMusic, reduceMotion: reduceMotion)
        } label: {
            Text(title).frame(maxWidth: .infinity).frame(height: 26)
                .contentShape(Rectangle())
        }
        .opacity(selected ? 1 : 0.7)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private extension View {
    func panelPage(active: Bool) -> some View {
        opacity(active ? 1 : 0)
            .transaction(value: active) { transaction in
                guard transaction.animation != nil else { return }
                transaction.animation = active
                    ? .easeOut(duration: 0.14).delay(0.055)
                    : .easeOut(duration: 0.075)
            }
            .allowsHitTesting(active)
            .disabled(!active)
            .accessibilityHidden(!active)
    }
}
