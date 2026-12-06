import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var library = APKLibraryStore()
    @State private var selectedTab: AppTab = .home
    @State private var showingAddSheet = false
    @State private var showingImporter = false
    @State private var selectedInstallMode: APKInstallMode = .android
    @State private var searchText = ""

    private var filteredApps: [APKApp] {
        guard !searchText.isEmpty else { return library.apps }
        return library.apps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.originalFilename.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topNavigation
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search your apps…", text: $searchText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 15)
                .frame(height: 48)
                .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 15))
                .padding(.horizontal, 20)
                .padding(.top, 12)

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        switch selectedTab {
                        case .home:
                            homeContent
                        case .library:
                            libraryContent
                        case .android:
                            androidContent
                        case .settings:
                            settingsContent
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 820)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(Color(uiColor: .systemBackground))
            .toolbar(.hidden, for: .navigationBar)
            .preferredColorScheme(.dark)
            .sheet(isPresented: $showingAddSheet) {
                addAppSheet
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.item],
                allowsMultipleSelection: true,
                onCompletion: handleImport
            )
            .alert("Import issue", isPresented: $library.showingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(library.errorMessage)
            }
        }
    }

    private var topNavigation: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    selectedTab = tab
                    searchText = ""
                } label: {
                    Text(tab.title)
                        .font(.system(size: 14, weight: selectedTab == tab ? .semibold : .medium))
                        .foregroundStyle(selectedTab == tab ? Color.white : Color.secondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background {
                            if selectedTab == tab {
                                Capsule().fill(Color.indigo.opacity(0.32))
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(Color(uiColor: .secondarySystemBackground), in: Capsule())
        .padding(.top, 12)
    }

    private var homeContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Pocket Emulator")
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                    Text("Your local Android app library")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button { showingAddSheet = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 46, height: 46)
                        .background(Color(uiColor: .secondarySystemBackground), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add APK")
            }

            if library.apps.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.secondary)
                        .frame(width: 62, height: 62)
                        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
                    Text("Add your first app")
                        .font(.title2.bold())
                    Text("Import an APK or Android app bundle from Files. Imported packages are stored locally on this iPad.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button { showingAddSheet = true } label: {
                        Label("Choose APK or bundle", systemImage: "plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemBackground).opacity(0.65), in: RoundedRectangle(cornerRadius: 24))
            } else {
                HStack {
                    Text("Recently added").font(.headline)
                    Spacer()
                    Button("View library") { selectedTab = .library }
                        .font(.subheadline.weight(.semibold))
                }
                ForEach(library.apps.prefix(4)) { app in
                    appRow(app)
                }
            }

            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.cyan)
                Text("APK import and local library are available. Android execution and the direct translation layer are still under development.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cyan.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var libraryContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Library").font(.system(size: 27, weight: .bold, design: .rounded))
                    Text("\(library.apps.count) imported package\(library.apps.count == 1 ? "" : "s")")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Button { showingAddSheet = true } label: {
                    Image(systemName: "plus").font(.headline).frame(width: 44, height: 44)
                        .background(Color(uiColor: .secondarySystemBackground), in: Circle())
                }
                .buttonStyle(.plain)
            }
            if filteredApps.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: searchText.isEmpty ? "square.stack.3d.up" : "magnifyingglass")
                        .font(.system(size: 32))
                        .foregroundStyle(.secondary)
                    Text(searchText.isEmpty ? "Your library is empty" : "No matching apps")
                        .font(.headline)
                    Text(searchText.isEmpty ? "Import an APK, XAPK, APKM or APKS package to get started." : "Try a different search.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 42)
            } else {
                ForEach(filteredApps) { app in appRow(app) }
            }
        }
    }

    private var androidContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Android").font(.system(size: 27, weight: .bold, design: .rounded))
            HStack(spacing: 14) {
                Image(systemName: "cpu").font(.system(size: 26)).foregroundStyle(.cyan)
                    .frame(width: 56, height: 56)
                    .background(Color.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Android virtual machine").font(.headline)
                    Text("ARM64 · QEMU · Local execution").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("IN DEVELOPMENT")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.orange)
            }
            .padding(16)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))

            Text("The Android guest image, boot configuration and persistent data disk have not yet been integrated. This screen will become the Android boot and device-management panel when those components are ready.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button { showingAddSheet = true } label: {
                Label("Import an Android package", systemImage: "plus")
                    .frame(maxWidth: .infinity).padding(.vertical, 13)
            }
            .buttonStyle(.borderedProminent).tint(.indigo)
        }
    }

    private var settingsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Settings").font(.system(size: 27, weight: .bold, design: .rounded))
            settingsRow("Storage location", value: "On this iPad", icon: "internaldrive")
            settingsRow("Imported packages", value: "\(library.apps.count)", icon: "square.stack.3d.up")
            settingsRow("Execution mode", value: "Not yet available", icon: "cpu")
            settingsRow("JIT", value: "Not required for importing", icon: "bolt")
            Text("A signing certificate (.p12) is not an Android runtime. It may be relevant to signing an iOS app for installation, but it cannot make arbitrary Android APKs execute on iPadOS or enable JIT by itself.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(14)
                .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    private var addAppSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add to Pocket Emulator").font(.title2.bold())
            Text("Choose how you want the package to be used.")
                .font(.subheadline).foregroundStyle(.secondary)
            modeCard(
                title: "Translation Layer",
                subtitle: "Intended to run supported games directly on iPadOS without booting Android.",
                icon: "bolt.fill",
                tint: .cyan,
                mode: .translation
            )
            modeCard(
                title: "Android",
                subtitle: "Store the package for installation inside the Android virtual machine.",
                icon: "device.phone",
                tint: .blue,
                mode: .android
            )
            Button("Cancel") { showingAddSheet = false }
                .frame(maxWidth: .infinity).padding(.top, 4)
        }
        .padding(22)
        .background(Color(uiColor: .systemBackground))
    }

    private func modeCard(title: String, subtitle: String, icon: String, tint: Color, mode: APKInstallMode) -> some View {
        Button {
            selectedInstallMode = mode
            showingAddSheet = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { showingImporter = true }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(tint)
                    .frame(width: 48, height: 48)
                    .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 17))
        }
        .buttonStyle(.plain)
    }

    private func appRow(_ app: APKApp) -> some View {
        HStack(spacing: 13) {
            Image(systemName: "app.fill")
                .font(.system(size: 22))
                .foregroundStyle(.indigo)
                .frame(width: 52, height: 52)
                .background(Color.indigo.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))
            VStack(alignment: .leading, spacing: 4) {
                Text(app.name).font(.headline).lineLimit(1)
                Text("\(app.fileExtension.uppercased()) · \(app.formattedSize) · \(app.mode.title)")
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                Text("Imported · execution not available yet")
                    .font(.caption2).foregroundStyle(.orange)
            }
            Spacer(minLength: 4)
            Menu {
                Button(role: .destructive) { library.remove(app) } label: {
                    Label("Delete", systemImage: "trash")
                }
                ShareLink(item: library.fileURL(for: app)) {
                    Label("Export package", systemImage: "square.and.arrow.up")
                }
            } label: {
                Image(systemName: "ellipsis").font(.headline).foregroundStyle(.secondary)
                    .frame(width: 36, height: 40)
                    .contentShape(Rectangle())
            }
        }
        .padding(12)
        .background(Color(uiColor: .secondarySystemBackground).opacity(0.7), in: RoundedRectangle(cornerRadius: 18))
    }

    private func settingsRow(_ title: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(.secondary).frame(width: 26)
            Text(title)
            Spacer()
            Text(value).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(15)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            library.importFiles(urls, mode: selectedInstallMode)
        case .failure(let error):
            library.report(error.localizedDescription)
        }
    }
}

private enum AppTab: String, CaseIterable, Identifiable {
    case home, library, android, settings
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum APKInstallMode: String, Codable {
    case translation
    case android
    var title: String {
        switch self {
        case .translation: return "Translation Layer"
        case .android: return "Android"
        }
    }
}

struct APKApp: Identifiable, Codable {
    var id: UUID
    var name: String
    var originalFilename: String
    var storedFilename: String
    var fileExtension: String
    var byteCount: Int64
    var mode: APKInstallMode
    var importedAt: Date

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
    }
}

@MainActor
final class APKLibraryStore: ObservableObject {
    @Published private(set) var apps: [APKApp] = []
    @Published var showingError = false
    @Published var errorMessage = ""

    private let fileManager = FileManager.default
    private let folderName = "ImportedPackages"
    private let indexName = "library.json"

    init() { load() }

    private var folderURL: URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent(folderName, isDirectory: true)
    }

    private var indexURL: URL { folderURL.appendingPathComponent(indexName) }

    func importFiles(_ urls: [URL], mode: APKInstallMode) {
        do {
            try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true)
            for source in urls {
                let hasAccess = source.startAccessingSecurityScopedResource()
                defer { if hasAccess { source.stopAccessingSecurityScopedResource() } }

                let ext = source.pathExtension.lowercased()
                guard ["apk", "xapk", "apkm", "apks"].contains(ext) else {
                    throw ImportError.unsupportedFile(source.lastPathComponent)
                }
                let id = UUID()
                let safeName = source.lastPathComponent.replacingOccurrences(of: "/", with: "_")
                let storedName = "\(id.uuidString)-\(safeName)"
                let destination = folderURL.appendingPathComponent(storedName)
                try fileManager.copyItem(at: source, to: destination)
                let values = try destination.resourceValues(forKeys: [.fileSizeKey])
                let app = APKApp(
                    id: id,
                    name: source.deletingPathExtension().lastPathComponent,
                    originalFilename: source.lastPathComponent,
                    storedFilename: storedName,
                    fileExtension: ext,
                    byteCount: Int64(values.fileSize ?? 0),
                    mode: mode,
                    importedAt: Date()
                )
                apps.insert(app, at: 0)
            }
            try save()
        } catch {
            report(error.localizedDescription)
        }
    }

    func remove(_ app: APKApp) {
        let url = folderURL.appendingPathComponent(app.storedFilename)
        try? fileManager.removeItem(at: url)
        apps.removeAll { $0.id == app.id }
        do { try save() } catch { report(error.localizedDescription) }
    }

    func fileURL(for app: APKApp) -> URL {
        folderURL.appendingPathComponent(app.storedFilename)
    }

    func report(_ message: String) {
        errorMessage = message
        showingError = true
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([APKApp].self, from: data) else { return }
        apps = decoded.filter { fileManager.fileExists(atPath: folderURL.appendingPathComponent($0.storedFilename).path) }
    }

    private func save() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(apps).write(to: indexURL, options: .atomic)
    }

    private enum ImportError: LocalizedError {
        case unsupportedFile(String)
        var errorDescription: String? {
            switch self {
            case .unsupportedFile(let name):
                return "Unsupported package: \(name). Choose APK, XAPK, APKM or APKS."
            }
        }
    }
}
