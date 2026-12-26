import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct Shortcut: Identifiable {
  let id: String
  let url: URL?
  let name: String
  let image: NSImage
  init(_ id: String) {
    self.id = id
    let workspace = NSWorkspace.shared
    let resolved =
      id.hasPrefix("/")
      ? URL(fileURLWithPath: id) : workspace.urlForApplication(withBundleIdentifier: id)
    if let u = resolved, FileManager.default.fileExists(atPath: u.path) {
      url = u
      name = FileManager.default.displayName(atPath: u.path).replacingOccurrences(
        of: ".app", with: "", options: .backwards)
      image = workspace.icon(forFile: u.path)
    } else {
      url = nil
      name = (id as NSString).lastPathComponent
      image =
        NSImage(
          systemSymbolName: "questionmark.app", accessibilityDescription: L("Bulunamadı", "Missing")
        )
        ?? NSImage()
    }
  }
}
final class Shortcuts: ObservableObject {
  @Published private(set) var items = [Shortcut]()
  private let defaults: UserDefaults
  private let key = "quickApps.v1"
  init(_ defaults: UserDefaults = .standard) {
    self.defaults = defaults
    var seen = Set<String>()
    items = (defaults.stringArray(forKey: key) ?? []).filter {
      !$0.isEmpty && seen.insert($0).inserted
    }.map(Shortcut.init)
  }
  private func save() { defaults.set(items.map(\.id), forKey: key) }
  func add(_ urls: [URL]) {
    for url in urls where url.pathExtension.lowercased() == "app" {
      guard let bundle = Bundle(url: url), bundle.executableURL != nil else { continue }
      var id = bundle.bundleIdentifier ?? url.path
      if NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)?.resolvingSymlinksInPath()
        != url.resolvingSymlinksInPath()
      {
        id = url.path
      }
      guard !items.contains(where: { $0.id == id || $0.url == url }) else { continue }
      items.append(Shortcut(id))
    }
    save()
  }
  func remove(_ id: String) {
    items.removeAll { $0.id == id }
    save()
  }
  func move(_ id: String, _ by: Int) {
    guard let i = items.firstIndex(where: { $0.id == id }), items.indices.contains(i + by) else {
      return
    }
    items.swapAt(i, i + by)
    save()
  }
}
struct QuickAccess: View {
  let m: Monitor
  @ObservedObject var library: Shortcuts
  var preview = false
  @State private var editing = false
  @State private var hovered: String?
  @State private var running = Set<String>()
  private func refresh() {
    running = Set(
      NSWorkspace.shared.runningApplications.flatMap {
        [$0.bundleIdentifier, $0.bundleURL?.path].compactMap { $0 }
      })
  }
  private func choose() {
    m.picking = true
    let panel = NSOpenPanel()
    panel.title = L("Kısayollar", "Shortcuts")
    panel.prompt = L("Ekle", "Add")
    panel.allowedContentTypes = [.applicationBundle]
    panel.allowsMultipleSelection = true
    panel.canChooseDirectories = false
    panel.directoryURL = URL(fileURLWithPath: "/Applications")
    NSApp.activate(ignoringOtherApps: true)
    panel.level = .floating
    if panel.runModal() == .OK {
      let before = library.items.count
      library.add(panel.urls)
      let n = library.items.count - before
      m.notify(
        n > 0
          ? L("Eklenen", "Added") + " \(n)"
          : L("Yeni uygulama eklenmedi", "No apps added"))
    }
    m.picking = false
    m.pinned = true
  }
  private func launch(_ entry: Shortcut) {
    guard let url = entry.url, FileManager.default.fileExists(atPath: url.path) else {
      m.notify(L("Uygulama bulunamadı", "App not found"))
      return
    }
    NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, err in
      DispatchQueue.main.async {
        if err != nil {
          m.notify(L("Uygulama açılamadı", "Could not launch app"))
        } else {
          m.close()
        }
      }
    }
  }
  var body: some View {
    if preview { favorites } else { fullList }
  }
  @MainActor static let suggestions = Array(
    [
      "com.apple.Safari", "com.apple.mail", "com.apple.Notes", "com.apple.Maps", "com.apple.Music",
      "com.apple.Photos", "com.apple.Preview", "com.apple.calculator",
    ].map(Shortcut.init).filter { $0.url != nil }.prefix(6))
  private var favorites: some View {
    VStack(spacing: 9) {
      HStack {
        Button {
          m.navigate(.shortcuts)
        } label: {
          HStack(spacing: 5) {
            Text(L("Kısayollar", "Shortcuts")).font(.headline)
            Image(systemName: "chevron.forward").font(.caption2).foregroundStyle(subdued)
          }
        }
        Spacer()
        Button(action: choose) {
          Image(systemName: "plus").font(.system(size: 12, weight: .semibold)).frame(
            width: 24, height: 24
          ).background(ink.opacity(0.08), in: Circle())
        }.help(L("Uygulama ekle", "Add app")).accessibilityLabel(L("Uygulama ekle", "Add app"))
      }
      if library.items.isEmpty {
        Text(L("Önerilenler", "Suggested")).font(.caption).foregroundStyle(subdued)
          .frame(maxWidth: .infinity, alignment: .leading)
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 3), spacing: 6
        ) {
          ForEach(Self.suggestions) { app in
            Button {
              if let url = app.url {
                library.add([url])
                m.notify(String(format: L("%@ eklendi", "Added %@"), app.name))
              }
            } label: {
              Image(nsImage: app.image).resizable().scaledToFit().frame(width: 44, height: 44)
                .overlay(alignment: .bottomTrailing) {
                  Image(systemName: "plus.circle.fill").symbolRenderingMode(.palette)
                    .foregroundStyle(light ? Color.white : Color.black, mint).font(
                      .system(size: 13)
                    ).background(base, in: Circle())
                }
            }.buttonStyle(WidgetButton()).help(L("Ekle", "Add") + " " + app.name)
              .accessibilityLabel(L("Ekle", "Add") + " " + app.name)
          }
        }
        Spacer(minLength: 0)
        Button(action: choose) {
          Label(L("Uygulama ekle", "Add app"), systemImage: "plus").font(
            .system(size: 12, weight: .semibold)
          ).padding(.horizontal, 13).frame(height: 30).background(mint, in: Capsule())
            .foregroundStyle(light ? Color.white : Color.black)
        }.buttonStyle(WidgetButton()).lineLimit(1).minimumScaleFactor(0.8)
      } else {
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 3), spacing: 9
        ) {
          ForEach(library.items.prefix(m.message.isEmpty ? 9 : 6)) { item in
            Button {
              launch(item)
            } label: {
              Image(nsImage: item.image).resizable().scaledToFit().frame(width: 44, height: 44)
                .padding(2).background(ink.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            }.buttonStyle(WidgetButton()).help(item.name).accessibilityLabel(item.name)
          }
        }
        Spacer(minLength: 0)
      }
      if !m.message.isEmpty { Text(m.message).font(.caption).foregroundStyle(subdued).lineLimit(1) }
    }
  }
  private var fullList: some View {

    VStack(spacing: 10) {
      if !library.items.isEmpty {
        HStack(spacing: 14) {
          Button(action: choose) {
            Label(L("Uygulama ekle", "Add app"), systemImage: "plus.circle.fill").foregroundStyle(
              mint)
          }
          Spacer()
          Text(m.message).lineLimit(1).font(.caption).foregroundStyle(subdued)
          Button(editing ? L("Bitti", "Done") : L("Düzenle", "Edit")) { editing.toggle() }
            .foregroundStyle(
              editing ? mint : lilac
            ).disabled(library.items.isEmpty && !editing)
        }.frame(height: 24)
      }
      if library.items.isEmpty {
        Spacer()
        Button(action: choose) {
          Label(L("Uygulama ekle", "Add app"), systemImage: "plus")
        }
        .buttonStyle(FirstAppStyle())
        .accessibilityHint(
          L("Bir veya daha fazla uygulama seçebilirsin.", "Choose one or more apps."))
        Spacer()
      } else {
        ScrollView {
          LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 8
          ) {
            ForEach(library.items) { item in
              VStack(spacing: 3) {
                Image(nsImage: item.image).resizable().aspectRatio(contentMode: .fit).frame(
                  width: editing ? 34 : 46, height: editing ? 34 : 46)
                Text(item.name).font(.system(size: 11, weight: .medium)).lineLimit(editing ? 1 : 2)
                  .minimumScaleFactor(0.9).multilineTextAlignment(.center).padding(.horizontal, 3)
                  .truncationMode(.tail).frame(maxWidth: .infinity).frame(
                    height: editing ? 14 : 26, alignment: .center)
                if editing {
                  HStack(spacing: 0) {
                    Button {
                      library.move(item.id, -1)
                    } label: {
                      Image(systemName: "chevron.left").frame(width: 22, height: 20)
                    }.disabled(item.id == library.items.first?.id).help(
                      L("Öne taşı", "Move earlier"))
                    Button {
                      library.remove(item.id)
                      if library.items.isEmpty { editing = false }
                    } label: {
                      Image(systemName: "minus.circle.fill").foregroundStyle(.red).frame(
                        width: 24, height: 20)
                    }.help(L("Listeden kaldır", "Remove shortcut")).accessibilityLabel(
                      L("Listeden kaldır", "Remove shortcut"))
                    Button {
                      library.move(item.id, 1)
                    } label: {
                      Image(systemName: "chevron.right").frame(width: 22, height: 20)
                    }.disabled(item.id == library.items.last?.id).help(
                      L("Sona doğru taşı", "Move later"))
                  }.font(.caption)
                } else {
                  Circle().fill(running.contains(item.id) ? mint : Color.clear).frame(
                    width: 5, height: 5)
                }
              }.frame(height: 91).frame(maxWidth: .infinity).background(
                hovered == item.id ? (light ? Color(white: 0.84) : Color(white: 0.19)) : tile,
                in: RoundedRectangle(cornerRadius: 13)
              )
              .overlay {
                if !editing {
                  Button {
                    launch(item)
                  } label: {
                    Color.clear.contentShape(Rectangle())
                  }.accessibilityLabel(item.name).help(item.name)
                }
              }
              .onHover { hovered = $0 ? item.id : nil }
            }
          }
        }.scrollIndicators(.hidden)
      }
    }.onAppear { refresh() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(
          for: NSWorkspace.didLaunchApplicationNotification)
      ) { _ in refresh() }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(
          for: NSWorkspace.didTerminateApplicationNotification)
      ) { _ in refresh() }
  }
}

private struct FirstAppStyle: ButtonStyle {
  @State private var hovering = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    VStack(spacing: 8) {
      Image(systemName: "square.grid.2x2").font(.largeTitle).foregroundStyle(mint)
      Text(L("İlk uygulamanı ekle", "Add your first app")).font(.headline)
      Text(L("Bir veya daha fazla uygulama seçebilirsin.", "Choose one or more apps."))
        .foregroundStyle(subdued).font(.caption)
      configuration.label
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(light ? Color.white : Color.black)
        .padding(.horizontal, 18).frame(minWidth: 134, minHeight: 34)
        .background(mint, in: Capsule())
        .brightness(configuration.isPressed ? -0.12 : hovering ? 0.06 : 0)
        .shadow(color: mint.opacity(hovering ? 0.24 : 0), radius: 5, y: 2)
        .scaleEffect(reduceMotion ? 1 : configuration.isPressed ? 0.96 : hovering ? 1.035 : 1)
        .padding(.top, 6)
    }
    .contentShape(Rectangle())
    .onHover { hovering = $0 }
    .animation(reduceMotion ? nil : .easeOut(duration: 0.13), value: hovering)
    .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
  }
}
