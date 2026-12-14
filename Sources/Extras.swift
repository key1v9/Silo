import SwiftUI

struct Tasks: View {
    @ObservedObject var m: Model
    @State private var draft = ""
    func add() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        m.todos.insert(Todo(text: text), at: 0)
        draft = ""
    }
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                TextField("What are you working on?", text: $draft).textFieldStyle(.plain).onSubmit(add)
                Icon(symbol: "plus", label: "Add task", size: 24, action: add)
            }
            Divider()
            ScrollView {
                if m.todos.isEmpty {
                    Text("Add a task for this session").foregroundStyle(.secondary).padding(.top, 14)
                }
                ForEach(m.todos) { todo in
                    HStack {
                        Button {
                            if let i = m.todos.firstIndex(where: { $0.id == todo.id }) {
                                m.todos[i].done.toggle()
                            }
                        } label: {
                            Image(systemName: todo.done ? "checkmark.circle.fill" : "circle")
                            Text(todo.text).strikethrough(todo.done).lineLimit(1)
                        }.opacity(todo.done ? 0.5 : 1)
                        Spacer()
                        Button { m.todos.removeAll { $0.id == todo.id } } label: {
                            Image(systemName: "xmark").foregroundStyle(.secondary)
                        }.help("Remove task")
                    }.frame(height: 22)
                }
            }
        }.padding(12).background(.black.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct Artwork: View {
    @ObservedObject var player: Spotify
    let size: CGFloat
    var body: some View {
        AsyncImage(url: player.cover) { image in image.resizable().scaledToFill() }
            placeholder: { Image(systemName: "music.note") }
            .frame(width: size, height: size).background(.white.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: size < 30 ? size / 2 : 9))
    }
}

private struct TrackProgress: View {
    let playback: Playback

    var body: some View {
        TimelineView(.periodic(from: playback.sampledAt, by: 1)) { context in
            let elapsed = playback.elapsed(at: context.date)
            HStack(spacing: 8) {
                Text(Playback.timestamp(elapsed))
                ProgressView(value: elapsed, total: playback.duration)
                    .progressViewStyle(.linear).tint(.white)
                Text(Playback.timestamp(playback.duration))
            }
            .font(.system(size: 11).monospacedDigit())
            .foregroundStyle(.white.opacity(0.75))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Track progress")
            .accessibilityValue("\(Playback.timestamp(elapsed)) of \(Playback.timestamp(playback.duration))")
        }
    }
}

struct Music: View {
    @ObservedObject var player: Spotify
    var body: some View {
        VStack(spacing: 5) {
            if player.connected {
                HStack(spacing: 12) {
                    Artwork(player: player, size: 38)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(player.title.isEmpty ? "Spotify" : player.title).fontWeight(.semibold)
                        Text(player.artist.isEmpty ? "Choose a track in Spotify" : player.artist).opacity(0.6)
                    }.lineLimit(1)
                    Spacer()
                }
                if player.playback.duration > 0 {
                    TrackProgress(playback: player.playback)
                }
                HStack(spacing: 20) {
                    Icon(symbol: "backward.fill", label: "Previous") { player.send(.previous) }
                    Icon(symbol: player.playback.playing ? "pause.fill" : "play.fill",
                         label: player.playback.playing ? "Pause" : "Play", size: 36, action: player.toggle)
                    Icon(symbol: "forward.fill", label: "Next") { player.send(.next) }
                }
            } else {
                Text(player.error.isEmpty ? "Control Spotify without leaving your work." : player.error)
                    .foregroundStyle(.secondary).multilineTextAlignment(.center)
                Button(player.error.isEmpty ? "Connect Spotify" : "Try again") {
                    player.enabled = true
                    player.error = ""
                    player.refresh()
                }.padding(9).background(.white.opacity(0.12), in: Capsule())
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(.horizontal, 12).padding(.vertical, 6)
            .background(.black.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct Options: View {
    @ObservedObject var m: Model
    @ObservedObject var player: Spotify
    @State private var focus = 25
    @State private var rest = 5
    @AppStorage("chime") var chime = true
    var body: some View {
        VStack(spacing: 15) {
            HStack {
                ForEach([25, 50], id: \.self) { minutes in
                    Button {
                        focus = minutes
                        rest = minutes / 5
                    } label: {
                        Text("\(minutes) min / \(minutes / 5) min").frame(maxWidth: .infinity).padding(9)
                            .background(.white.opacity(focus == minutes && rest == minutes / 5 ? 0.2 : 0.06), in: Capsule())
                    }
                }
            }
            Stepper("Focus · \(focus) min", value: $focus, in: 1...180)
            Stepper("Break · \(rest) min", value: $rest, in: 1...60)
            Divider()
            Toggle("Play a chime at transitions", isOn: $chime).frame(maxWidth: .infinity, alignment: .leading)
            if player.enabled {
                Button("Disconnect Spotify") { player.enabled = false; player.error = ""; m.music = false }
            }
            Spacer()
            Button {
                m.session.reset(focus: focus, rest: rest)
                m.settings = false
            } label: {
                Text("Apply and reset rounds").frame(maxWidth: .infinity).padding(10)
                    .background(.white.opacity(0.13), in: Capsule())
            }
        }.onAppear { focus = m.session.focus; rest = m.session.rest }
    }
}
