import AppKit
import SwiftUI
import UserNotifications

struct Tools: View {
  let m: Monitor

  @AppStorage("alerts") var alerts = false
  @State var targeted = false
  func card(_ label: String, _ icon: String, _ color: Color = mint, _ action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      HStack(spacing: 8) {
        Image(systemName: icon).foregroundStyle(color).frame(width: 19)
        Text(label).lineLimit(1).minimumScaleFactor(0.8)
        Spacer()
      }.padding(.horizontal, 11).frame(height: 40).background(
        tile, in: RoundedRectangle(cornerRadius: 12)
      ).contentShape(Rectangle())
    }
  }
  var body: some View {
    VStack(spacing: 10) {
      if let mod = m.section, mod.enabled {
        HStack {
          Button {
            m.navigate(.tools)
          } label: {
            HStack(spacing: 4) {
              Image(systemName: "chevron.backward")
              Text(L("Geri", "Back"))
            }.foregroundStyle(subdued)
          }
          Spacer()
          if mod == .focus {
            Button {
              m.setPomodoro(!m.pomodoro)
            } label: {
              Label("Pomodoro", systemImage: m.pomodoro ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(m.pomodoro ? mint : subdued)
            }.disabled(m.deadline != nil).accessibilityAddTraits(m.pomodoro ? .isSelected : [])
            Spacer()
          }
          Label(mod.title, systemImage: mod.symbol).foregroundStyle(mod.color)
        }
        .frame(height: 23)
        switch mod {
        case .focus: focus
        case .shelf: shelf
        case .media: MediaPane(session: m.media)

        }
      } else {
        let available = Module.allCases.filter { $0.enabled && $0 != .media }
        if available.isEmpty {
          Spacer()
          Text(L("Araçlar kapalı. Ayarlardan etkinleştirebilirsin.", "Enable tools in Settings."))
            .foregroundStyle(subdued)
        } else {
          HStack(spacing: 12) {
            ForEach(available) { mod in
              Button {
                m.navigate(.tools, to: mod)
              } label: {
                VStack(spacing: 12) {

                  Image(systemName: mod.symbol).font(.system(size: 26, weight: .medium))
                    .foregroundStyle(mod.color).frame(width: 58, height: 58).background(
                      mod.color.opacity(0.13), in: Circle())
                  Text(mod.title).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                  Text(
                    mod == .focus
                      ? (m.deadline != nil
                        ? m.timeLabel : L("Zamanlayıcı ve Pomodoro", "Timer & Pomodoro"))
                      : L("Dosyaları buraya sürükle", "Drag files here")
                  ).font(.caption).foregroundStyle(subdued).multilineTextAlignment(.center)
                    .lineLimit(2).frame(height: 32)
                }.padding(.horizontal, 8).frame(maxWidth: .infinity).frame(height: 188).background(
                  tile, in: RoundedRectangle(cornerRadius: 18)
                ).contentShape(Rectangle())
              }
            }
          }
        }
        Spacer()
      }
    }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }
  var focus: some View {
    VStack(spacing: 10) {
      if m.pomodoro {
        Text(
          (m.resting ? L("Mola", "Break") : L("Odak", "Focus")) + " · "
            + L("Tamamlanan tur", "Rounds completed") + " "
            + m.rounds.formatted(.number.locale(Language.locale))
        ).foregroundStyle(mint).frame(height: 27)
      } else {
        HStack {
          ForEach([5, 15, 25, 50], id: \.self) { n in
            Button {
              m.minutes = n
              m.resetClock()
            } label: {
              Text("\(n) " + L("dk", "min")).frame(maxWidth: .infinity).padding(.vertical, 6)
                .background(m.minutes == n ? mint.opacity(0.22) : tile, in: Capsule())
            }
          }
        }.disabled(m.deadline != nil)
      }
      HStack(spacing: 22) {
        Button {
          m.minutes = max(1, m.minutes - 1)
          m.resetClock()
        } label: {
          Image(systemName: "minus.circle").font(.title2).accessibilityLabel("−1 " + L("dk", "min"))
        }.disabled(m.deadline != nil || m.pomodoro)
        Text(m.timeLabel).monospacedDigit().font(
          .system(size: 42, weight: .medium, design: .rounded))
        Button {
          m.minutes = min(99, m.minutes + 1)
          m.resetClock()
        } label: {
          Image(systemName: "plus.circle").font(.title2).accessibilityLabel("+1 " + L("dk", "min"))
        }.disabled(m.deadline != nil || m.pomodoro)
      }
      ProgressView(value: Double(m.remaining), total: Double(m.minutes * 60)).tint(mint)
      HStack {
        card(
          m.deadline == nil ? L("Başlat", "Start") : L("Duraklat", "Pause"),
          m.deadline == nil ? "play.fill" : "pause.fill"
        ) { m.startPause() }
        card(L("Sıfırla", "Reset"), "arrow.counterclockwise", lilac) { m.resetClock() }
      }
      alertsButton
    }
  }
  var alertsButton: some View {
    Button {
      if alerts {
        alerts = false
        return
      }
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
        DispatchQueue.main.async {
          alerts = ok
          if !ok { m.alert(L("Bildirim izni yok", "Notifications disabled")) }
        }
      }
    } label: {
      Label(
        alerts
          ? L("Zamanlayıcı bildirimleri açık", "Timer alerts on")
          : L("Zamanlayıcı bildirimlerini aç", "Enable timer alerts"),
        systemImage: alerts ? "bell.fill" : "bell"
      ).font(.caption).foregroundStyle(alerts ? mint : subdued)
    }
  }
  var shelf: some View {
    VStack(spacing: 8) {
      Button {
        m.pickFiles()
      } label: {
        Label(L("Dosya bırak veya seç", "Drop or choose files"), systemImage: "tray.and.arrow.down")
          .foregroundStyle(mint).frame(maxWidth: .infinity).frame(
            height: m.files.isEmpty ? 124 : 38
          ).background(
            targeted || m.dragPreview ? mint.opacity(0.24) : tile,
            in: RoundedRectangle(cornerRadius: 12))
      }
      ScrollView {
        LazyVStack(spacing: 4) {
          ForEach(m.files, id: \.self) { url in
            ShelfRow(m: m, url: url)
          }
        }
      }
      Button(L("Rafı kapat", "Close shelf")) { m.close() }
        .font(.caption).foregroundStyle(subdued)
    }.contentShape(Rectangle()).dropDestination(for: URL.self) { urls, _ in
      m.addFiles(urls)
    } isTargeted: {
      targeted = $0
    }
  }
}

private struct ShelfRow: View {
  let m: Monitor
  let url: URL
  @State private var missing = false
  @State private var icon: NSImage?
  @MainActor private static let icons: NSCache<NSURL, NSImage> = {
    let cache = NSCache<NSURL, NSImage>()
    cache.countLimit = 64
    return cache
  }()

  private func check() {
    missing = !FileManager.default.fileExists(atPath: url.path)
    if !missing {
      icon = Self.icons.object(forKey: url as NSURL) ?? NSWorkspace.shared.icon(forFile: url.path)
      if let icon { Self.icons.setObject(icon, forKey: url as NSURL) }
    }
  }
  var body: some View {
    HStack {
      Group {
        if let icon, !missing {
          Image(nsImage: icon).resizable()
        } else {
          Image(systemName: "questionmark.folder")
        }
      }.frame(width: 20, height: 20)
      Text(url.lastPathComponent).lineLimit(1).truncationMode(.middle)
      Spacer()
      if missing { Text(L("Bulunamadı", "Missing")).font(.caption).foregroundStyle(subdued) }
      Button {
        check()
        if !missing { NSWorkspace.shared.activateFileViewerSelecting([url]) }
      } label: {
        Image(systemName: "magnifyingglass").frame(width: 28, height: 26)
      }.accessibilityLabel(L("Finder’da göster", "Show in Finder")).help(
        L("Finder’da göster", "Show in Finder"))
      Button {
        m.files.removeAll { $0 == url }
      } label: {
        Image(systemName: "minus.circle").frame(width: 28, height: 26)
      }.accessibilityLabel(L("Raftan kaldır", "Remove from shelf")).help(
        L("Raftan kaldır", "Remove from shelf"))
    }.padding(.horizontal, 8).frame(height: 32).background(
      tile, in: RoundedRectangle(cornerRadius: 8)
    )
    .onAppear { check() }
    .onChange(of: m.open) { if m.open { check() } }
    .onDrag { missing ? NSItemProvider() : NSItemProvider(object: url as NSURL) }
  }
}
