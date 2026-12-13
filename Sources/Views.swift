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

struct Icon: View {
    let symbol: String
    let label: String
    var size: CGFloat = 30
    var action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: size * 0.4, weight: .semibold))
                .frame(width: size, height: size)
                .background(.white.opacity(hover ? 0.2 : 0.075), in: Circle())
        }.onHover { hover = $0 }.help(label).accessibilityLabel(label)
    }
}

struct Pill: View {
    @ObservedObject var m: Model
    @ObservedObject var player: Spotify
    var body: some View {
        HStack(spacing: 7) {
            HStack(spacing: 7) {
                Image(systemName: m.session.onBreak ? "cup.and.saucer.fill" : "timer")
                Text(String(format: "%02d:%02d", m.seconds / 60, m.seconds % 60))
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                HStack(spacing: 3) {
                    ForEach(1...4, id: \.self) { i in
                        Capsule().fill(m.color.opacity(i <= m.session.round ? 1 : 0.3))
                            .frame(width: i == m.session.round ? 12 : 5, height: 5)
                    }
                }
            }.foregroundStyle(m.color).help("Drag to move · Click to expand or collapse")
            if player.connected {
                Button {
                    m.music = true
                    m.expand(true)
                } label: { Artwork(player: player, size: 22) }
                .help("Show Spotify")
            }
            Icon(symbol: m.active ? "pause.fill" : "play.fill", label: m.action, size: 23, action: m.toggle)
            Icon(symbol: m.expanded ? "chevron.up" : "chevron.down", label: m.expanded ? "Collapse" : "Expand", size: 23) {
                m.expand(!m.expanded)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).glass(18)
    }
}

struct Detail: View {
    @ObservedObject var m: Model
    @ObservedObject var player: Spotify
    @State private var confirm = false

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button { m.settings.toggle() } label: {
                    Label("\(m.label) · Round \(m.session.round) of 4", systemImage: m.session.onBreak ? "cup.and.saucer.fill" : "timer")
                        .padding(.horizontal, 10).frame(height: 27).background(.white.opacity(0.08), in: Capsule())
                }.help("Choose durations")
                Spacer()
                if m.session.onBreak {
                    Button("Skip break") { m.session.next() }
                }
                Icon(symbol: m.settings ? "xmark" : "gearshape.fill", label: m.settings ? "Close settings" : "Settings", size: 27) {
                    m.settings.toggle()
                }
            }
            if m.settings {
                Options(m: m, player: player)
            } else {
                HStack(alignment: .center) {
                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text(String(format: "%02d", m.seconds / 60)).font(.system(size: 48, weight: .bold))
                        Text(String(format: ":%02d", m.seconds % 60)).font(.system(size: 22)).opacity(0.6)
                    }.monospacedDigit().foregroundStyle(m.color)
                    Spacer()
                    Icon(symbol: m.active ? "pause.fill" : "play.fill", label: m.action, size: 34, action: m.toggle)
                    Button {
                        if confirm {
                            m.session.reset(focus: m.session.focus, rest: m.session.rest)
                            confirm = false
                        } else { confirm = true }
                    } label: {
                        Label(confirm ? "Reset?" : "Stop", systemImage: "stop.fill")
                            .padding(.horizontal, 12).frame(height: 34).background(.white.opacity(0.08), in: Capsule())
                    }.help("Reset all four rounds")
                    .task(id: confirm) {
                        if confirm {
                            try? await Task.sleep(for: .seconds(3))
                            if !Task.isCancelled { confirm = false }
                        }
                    }
                }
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
                        ForEach(1...4, id: \.self) { i in
                            GeometryReader { geo in
                                let progress = i <= m.session.finished ? 1.0 : (i == m.session.round ? 1 - Double(m.seconds) / Double(m.session.duration) : 0)
                                Capsule().fill(.white.opacity(0.09)).overlay(alignment: .leading) {
                                    Capsule().fill(m.color).frame(width: geo.size.width * progress)
                                }
                            }
                        }
                    }.frame(height: 7)
                }
                if player.running {
                    HStack(spacing: 2) {
                        tab("Tasks", false)
                        tab("Music", true)
                    }.padding(3).background(.black.opacity(0.18), in: Capsule())
                } else {
                    Text("Tasks").fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .leading)
                }
                if m.music && player.running {
                    Music(player: player)
                } else {
                    Tasks(m: m)
                }
            }
            Spacer(minLength: 0)
        }.font(.system(size: 12)).padding(16).frame(maxWidth: .infinity, maxHeight: .infinity)
            .glass(27).animation(.easeOut(duration: 0.15), value: m.settings)
    }

    func tab(_ title: String, _ isMusic: Bool) -> some View {
        Button { m.music = isMusic } label: {
            Text(title).frame(maxWidth: .infinity).frame(height: 26)
                .background(.white.opacity(m.music == isMusic ? 0.12 : 0), in: Capsule())
                .contentShape(Rectangle())
        }.opacity(m.music == isMusic ? 1 : 0.6)
    }
}
