import SwiftUI

struct RootView: View {
    @State private var store = Store.shared
    @State private var query = ""
    @State private var selected: ASCApp?
    @AppStorage("profile") private var profile = ""
    @AppStorage("appearance") private var appearance = "system"
    @State private var addingAccount = false

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(app: selected, store: store)
                .frame(width: 260)
                .layoutPriority(1)
            Rectangle().fill(Theme.line).frame(width: 1)
            Group {
                if let app = selected {
                    DetailView(app: app, store: store) { selected = nil }
                } else {
                    AppList(store: store, query: $query, addAccount: { addingAccount = true }) { selected = $0 }
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity)
            // Clips the sides only: the top bar's glass runs up under the window buttons.
            .mask { Rectangle().ignoresSafeArea() }
        }
        .background(Theme.bg)
        .foregroundStyle(Theme.text)
        .font(Theme.font(13))
        .tint(Theme.accent)
        .preferredColorScheme(appearance == "light" ? .light : appearance == "dark" ? .dark : nil)
        .frame(minWidth: 760, minHeight: 480)
        .task { await store.load() }
        .task { await TwoFactor.watch() }
        .onChange(of: profile) { selected = nil; Task { await store.load() } }
        .sheet(isPresented: $addingAccount) { AddAccount { addingAccount = false; Task { await store.load() } }.font(Theme.font(13)) }
        // QA launch argument: -selectApp <app id> opens that app as soon as the list arrives.
        .onChange(of: store.apps.count) {
            if selected == nil, let id = UserDefaults.standard.string(forKey: "selectApp") { selected = store.apps.first { $0.id == id } }
        }
    }
}

struct Sidebar: View {
    let app: ASCApp?
    let store: Store

    var body: some View {
        VStack(spacing: 8) {
            Spacer()
            // Cyllene' own mark on the welcome screen; the open app's icon once one is picked.
            if let app {
                AppIcon(app: app, url: store.icons[app.id], size: 80)
            } else {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().scaledToFit().frame(width: 80, height: 80)
            }
            Text(app.map { $0.name } ?? "Welcome to Cyllene").font(Theme.font(17, .semibold))
            Text(app == nil ? "Select an app to get started." : app!.bundleId)
                .foregroundStyle(Theme.muted)
            Spacer()
            HStack {
                Link("Send Feedback", destination: URL(string: "mailto:info@jaybulb.com?subject=Cyllene")!)
                    .foregroundStyle(Theme.accent)
                Spacer()
                AccountMenu()
                Spacer()
                Text("v" + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"))
                    .foregroundStyle(Theme.muted)
            }
            .font(Theme.font(11))
        }
        .padding(16)
        .background(Theme.surface)
    }
}

struct AppList: View {
    let store: Store
    @Binding var query: String
    var addAccount: () -> Void = {}
    let pick: (ASCApp) -> Void
    @State private var resolving = UserDefaults.standard.bool(forKey: "resolveAll")  // QA launch argument: -resolveAll YES
    @State private var resolveOnly: Set<String>?
    @State private var agreement: String?
    @AppStorage("fleetView") private var view = UserDefaults.standard.bool(forKey: "fleetGrid") ? "grid" : "list"
    var grid: Bool { view == "grid" }

    var rejectedCount: Int { store.versions.values.filter { $0.contains { $0.state.contains("REJECT") } }.count }

    var shown: [ASCApp] {
        query.isEmpty ? store.apps : store.apps.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        Group {
            if let e = store.error {
                VStack(spacing: 0) {
                    Text(e).foregroundStyle(Theme.bad).padding().textSelection(.enabled)
                    Button("Add Your App Store Connect Key") { addAccount() }
                    Spacer()
                }
            } else {
                if view == "flow" {
                    CoverFlow(apps: shown, store: store, pick: pick)
                } else { ScrollView {
                    if grid {
                        // The fleet grid (4.1): every app at once, one card each, a chip per platform.
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12)], spacing: 12) {
                            ForEach(shown) { app in
                                Button { pick(app) } label: { AppCard(app: app, store: store) }.buttonStyle(.plain)
                                    .contextMenu { resolveItem(app) }
                            }
                        }
                        .padding(12)
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(shown) { app in
                                Button { pick(app) } label: { AppRow(app: app, store: store) }
                                    .buttonStyle(.plain)
                                    .contextMenu { resolveItem(app) }
                            }
                        }
                    }
                } }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .topBar { bar }
        // Captured so the body tracks resolveOnly; read only inside the sheet, the first right-click could open with the old nil and show the picker.
        .sheet(isPresented: $resolving) { [resolveOnly] in ResolveView(store: store, only: resolveOnly) { resolving = false }.font(Theme.font(13)) }
        .task { agreement = await Agreements.check() }
    }

    private var bar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { Task { await store.load() } } label: { Image(systemName: "arrow.clockwise") }
                    .buttonStyle(.plain).foregroundStyle(Theme.muted)
                    .opacity(store.loading ? 0.4 : 1)
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
                    TextField("Search Apps...", text: $query).textFieldStyle(.plain)
                }
                .padding(.horizontal, 10).padding(.vertical, 6)
                .modifier(GlassField())
                // List, grid, Cover Flow, then back to the list.
                Button { view = ["list": "grid", "grid": "flow"][view] ?? "list" } label: {
                    Image(systemName: ["list": "square.grid.2x2", "grid": "rectangle.stack", "flow": "list.bullet"][view] ?? "list.bullet")
                }
                .buttonStyle(.plain).foregroundStyle(Theme.muted).help(["list": "Fleet grid", "grid": "Cover Flow", "flow": "List"][view] ?? "List")
                if rejectedCount > 0 {
                    Button("Resolve All (\(rejectedCount))") { resolveOnly = nil; resolving = true }
                        .foregroundStyle(Theme.bad)
                        .modifier(GlassButton())
                }
            }
            .padding(12)
            if let agreement {
                HStack(spacing: 8) {
                    Image(systemName: "doc.badge.ellipsis").foregroundStyle(Theme.pending)
                    Text(agreement).font(Theme.font(12, .medium))
                    Spacer()
                    Link("Review", destination: URL(string: "https://developer.apple.com/account")!)
                }
                .padding(.horizontal, 12).padding(.bottom, 10)
            }
        }
    }
}

extension AppList {
    /// Answer one app's rejection without the picker.
    @ViewBuilder func resolveItem(_ app: ASCApp) -> some View {
        if (store.versions[app.id] ?? []).contains(where: { $0.state.contains("REJECT") }) {
            Button("Resolve \(app.name)") { resolveOnly = [app.id]; resolving = true }
        }
    }
}

struct AppRow: View {
    let app: ASCApp
    let store: Store

    var body: some View {
        HStack(spacing: 12) {
            AppIcon(app: app, url: store.icons[app.id], size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name).font(Theme.font(14, .semibold))
                ForEach(store.versions[app.id] ?? []) { v in
                    HStack(spacing: 6) {
                        Circle().fill(Theme.stateColor(v.state)).frame(width: 7, height: 7)
                        Text("\(v.version) on \(Theme.platform(v.platform))")
                            .font(Theme.font(11, .medium)).foregroundStyle(Theme.muted)
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 8).padding(.vertical, 8)
        .contentShape(Rectangle())
        .hoverable()
    }
}

struct AppCard: View {
    let app: ASCApp
    let store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                AppIcon(app: app, url: store.icons[app.id], size: 32)
                Text(app.name).font(Theme.font(13, .semibold)).lineLimit(1)
            }
            ForEach(store.versions[app.id] ?? []) { v in
                HStack(spacing: 6) {
                    Circle().fill(Theme.stateColor(v.state)).frame(width: 7, height: 7)
                    Text("\(Theme.platform(v.platform)) \(v.version)").font(Theme.font(11, .medium))
                    Spacer()
                    Text(Watch.words(v.state)).font(Theme.font(10)).foregroundStyle(Theme.muted).lineLimit(1)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
        .hoverable()
    }
}

struct AppIcon: View {
    let app: ASCApp
    let url: URL?
    let size: CGFloat

    var body: some View {
        AsyncImage(url: url) { img in img.resizable().scaledToFit() } placeholder: {
            Theme.surface.overlay(Text(String(app.name.prefix(1))).font(Theme.font(size * 0.45, .semibold)).foregroundStyle(Theme.accent))
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
    }
}

/// The search field: Liquid Glass on macOS 26, a faint fill before it, so the bar's material shows through.
struct GlassField: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) { content.glassEffect(.regular, in: Capsule()) } else { content.background(.quaternary.opacity(0.5), in: Capsule()) }
    }
}

extension View {
    /// A bar the page scrolls under. macOS 26 blurs what passes beneath it; older systems get the see-through bar material and a line.
    @ViewBuilder func topBar(@ViewBuilder _ bar: () -> some View) -> some View {
        if #available(macOS 26, *) {
            safeAreaBar(edge: .top, spacing: 0, content: bar)
        } else {
            safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) { bar(); Divider().overlay(Theme.line) }.background(.bar)
            }
        }
    }
}

// Liquid Glass on the one floating action; macOS 14 to 25 keep the plain button.
struct GlassButton: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) { content.buttonStyle(.glass) } else { content }
    }
}
