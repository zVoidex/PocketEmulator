import SwiftUI
import UniformTypeIdentifiers
import Security
import CryptoKit
import UIKit

struct ContentView: View {
    @Environment(\.openWindow) private var openWindow
    @StateObject private var library = APKLibraryStore()
    @StateObject private var certificates = SigningIdentityStore()

    @AppStorage("allowMultipleWindows") private var allowMultipleWindows = true

    @State private var selectedTab: AppTab = .apps
    @State private var searchText = ""
    @State private var searchVisible = false
    @State private var showingAddApp = false
    @State private var showingAddSource = false
    @State private var showingPackageImporter = false
    @State private var shouldPresentPackageImporter = false
    @State private var showingCertificateImporter = false
    @State private var showingCertificatePassword = false
    @State private var selectedInstallMode: APKInstallMode = .android
    @State private var pendingCertificateData: Data?
    @State private var certificatePassword = ""
    @State private var newSourceName = ""
    @State private var newSourceURL = ""
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var showingAlert = false
    @State private var sortByName = false

    private var filteredApps: [APKApp] {
        var result = library.apps
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.originalFilename.localizedCaseInsensitiveContains(searchText)
            }
        }
        return sortByName
            ? result.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            : result.sorted { $0.importedAt > $1.importedAt }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                if searchVisible {
                    searchBar
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        switch selectedTab {
                        case .sources:
                            sourcesContent
                        case .apps:
                            appsContent
                        case .settings:
                            settingsContent
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 36)
                    .frame(maxWidth: 1040)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .preferredColorScheme(.dark)
            .sheet(isPresented: $showingAddApp, onDismiss: {
                guard shouldPresentPackageImporter else { return }
                shouldPresentPackageImporter = false
                showingPackageImporter = true
            }) { addAppSheet.presentationDetents([.medium]) }
            .sheet(isPresented: $showingAddSource) { addSourceSheet.presentationDetents([.medium]) }
            .sheet(isPresented: $showingCertificatePassword) { certificatePasswordSheet.presentationDetents([.medium]) }
            .fileImporter(
                isPresented: $showingPackageImporter,
                allowedContentTypes: [.item],
                allowsMultipleSelection: true,
                onCompletion: handlePackageImport
            )
            .fileImporter(
                isPresented: $showingCertificateImporter,
                allowedContentTypes: [UTType(filenameExtension: "p12") ?? .data],
                allowsMultipleSelection: false,
                onCompletion: handleCertificateSelection
            )
            .alert(alertTitle, isPresented: $showingAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
            .onChange(of: library.showingError) { shouldShow in
                guard shouldShow else { return }
                alertTitle = "Pocket Emulator"
                alertMessage = library.errorMessage
                showingAlert = true
                library.clearError()
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            HStack(spacing: 0) {
                headerButton("plus") {
                    if selectedTab == .sources { showingAddSource = true }
                    else { showingAddApp = true }
                }
                headerDivider
                headerButton("questionmark") {
                    alertTitle = "Pocket Emulator Help"
                    alertMessage = "Imported Android packages are copied into this iPad's private app storage and saved in the library, so you do not need to download or import the same package again. Android execution is not connected yet. A .p12 signing identity is for app signing; it does not itself enable JIT."
                    showingAlert = true
                }
            }
            .padding(5)
            .background(Color(white: 0.13), in: Capsule())

            Spacer(minLength: 8)

            HStack(spacing: 2) {
                ForEach(AppTab.allCases) { tab in
                    Button {
                        selectedTab = tab
                        searchText = ""
                        searchVisible = false
                    } label: {
                        Text(tab.title)
                            .font(.system(size: 15, weight: selectedTab == tab ? .semibold : .medium))
                            .foregroundStyle(selectedTab == tab ? Color.blue : Color.white.opacity(0.88))
                            .padding(.horizontal, 17)
                            .padding(.vertical, 11)
                            .background {
                                if selectedTab == tab {
                                    Capsule().fill(Color.black.opacity(0.75))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(5)
            .background(Color(white: 0.13), in: Capsule())

            Spacer(minLength: 8)

            HStack(spacing: 0) {
                headerButton("link") {
                    if selectedTab == .sources { showingAddSource = true }
                    else {
                        selectedTab = .sources
                        showingAddSource = true
                    }
                }
                headerDivider
                Menu {
                    Button("Recently added") { sortByName = false }
                    Button("Name") { sortByName = true }
                } label: {
                    Image(systemName: "list.bullet.circle")
                        .font(.system(size: 18, weight: .medium))
                        .frame(width: 43, height: 43)
                        .contentShape(Rectangle())
                }
                .tint(.white)
                .accessibilityLabel("Sort apps")
            }
            .padding(5)
            .background(Color(white: 0.13), in: Capsule())

            headerButton("magnifyingglass") {
                withAnimation(.easeInOut(duration: 0.18)) {
                    searchVisible.toggle()
                    if !searchVisible { searchText = "" }
                }
            }
            .padding(5)
            .background(Color(white: 0.13), in: Circle())
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .frame(minHeight: 58)
    }

    private var headerDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.12))
            .frame(width: 1, height: 24)
    }

    private func headerButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .medium))
                .frame(width: 43, height: 43)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(selectedTab == .apps ? "Search apps…" : "Search sources…", text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 13))
    }

    private var appsContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("My Apps")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            if filteredApps.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "square.stack.3d.up")
                        .font(.system(size: 34))
                        .foregroundStyle(.white.opacity(0.55))
                    Text(searchText.isEmpty ? "No apps yet" : "No matching apps")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(searchText.isEmpty
                         ? "Tap + to import an APK, XAPK, APKM or APKS package. It will be saved locally."
                         : "Try another search.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)
                    Button { showingAddApp = true } label: {
                        Label("Import app", systemImage: "plus")
                            .font(.headline)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.30, green: 0.43, blue: 0.86))
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 64)
            } else {
                VStack(spacing: 10) {
                    ForEach(filteredApps) { app in appRow(app) }
                }

                Text("\(filteredApps.count) App\(filteredApps.count == 1 ? "" : "s") in total")
                    .font(.system(size: 17))
                    .foregroundStyle(.white.opacity(0.52))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
        }
    }

    private func appRow(_ app: APKApp) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 15)
                    .fill(LinearGradient(
                        colors: [Color(red: 0.26, green: 0.47, blue: 1), Color(red: 0.12, green: 0.30, blue: 0.91)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                Image(systemName: "app.fill")
                    .font(.system(size: 27, weight: .medium))
                    .foregroundStyle(.white)
            }
            .frame(width: 62, height: 62)

            VStack(alignment: .leading, spacing: 3) {
                Text(app.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(app.fileExtension.uppercased()) · \(app.formattedSize)")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.64))
                    .lineLimit(1)
                Text("Saved on this iPad")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.46))
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            Button {
                alertTitle = "Runtime not connected"
                alertMessage = "This package is saved locally, but Pocket Emulator does not yet contain a working Android execution backend. Importing an APK does not make iPadOS able to run it."
                showingAlert = true
            } label: {
                Text("Run")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(Color(red: 0.43, green: 0.55, blue: 0.94), in: Capsule())
            }
            .buttonStyle(.plain)

            Menu {
                ShareLink(item: library.fileURL(for: app)) {
                    Label("Export package", systemImage: "square.and.arrow.up")
                }
                Button(role: .destructive) { library.remove(app) } label: {
                    Label("Delete", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(.white.opacity(0.8))
                    .frame(width: 24, height: 40)
            }
        }
        .padding(16)
        .background(Color(red: 0.22, green: 0.29, blue: 0.49), in: RoundedRectangle(cornerRadius: 22))
    }

    private var sourcesContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Sources")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                Spacer()
                Button { showingAddSource = true } label: {
                    Label("Add source", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
            }

            if library.filteredSources(searchText).isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "link")
                        .font(.system(size: 32))
                        .foregroundStyle(.white.opacity(0.55))
                    Text("No sources added")
                        .font(.title3.weight(.semibold))
                    Text("Save repository URLs here for quick access. Package-feed browsing and installation are not connected yet.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 450)
                    Button { showingAddSource = true } label: {
                        Label("Add source URL", systemImage: "plus")
                            .padding(.horizontal, 18)
                            .padding(.vertical, 11)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.30, green: 0.43, blue: 0.86))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 55)
            } else {
                ForEach(library.filteredSources(searchText)) { source in
                    HStack(spacing: 12) {
                        Image(systemName: "shippingbox")
                            .font(.system(size: 20))
                            .frame(width: 46, height: 46)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 13))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(source.name).font(.headline)
                            Text(source.url).font(.caption).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
                        }
                        Spacer()
                        Menu {
                            Button {
                                if let url = URL(string: source.url) { UIApplication.shared.open(url) }
                            } label: { Label("Open URL", systemImage: "safari") }
                            Button(role: .destructive) { library.removeSource(source) } label: {
                                Label("Remove source", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis").padding(10)
                        }
                    }
                    .padding(12)
                    .background(Color(white: 0.13), in: RoundedRectangle(cornerRadius: 17))
                }
            }
        }
    }

    private var settingsContent: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Settings")
                .font(.system(size: 34, weight: .bold, design: .rounded))

            settingsSection("APP BEHAVIOUR") {
                Toggle(isOn: $allowMultipleWindows) {
                    Label("Allow multiple windows", systemImage: "rectangle.on.rectangle")
                        .font(.headline)
                }
                .tint(.blue)

                Text("Pocket Emulator supports iPad multitasking and multiple windows. Split View and Slide Over placement are controlled by iPadOS.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button {
                    guard allowMultipleWindows else { return }
                    openWindow(id: "main")
                } label: {
                    Label("Open another window", systemImage: "plus.rectangle.on.rectangle")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .disabled(!allowMultipleWindows)
                .padding(.top, 4)
            }

            settingsSection("LOCAL STORAGE") {
                Label("Automatic package saving", systemImage: "externaldrive")
                    .font(.headline)
                Text("Enabled · Imported APKs and bundles are copied into this app's private storage and the library index is saved automatically. You do not need to download or import the same package again after closing the app.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack {
                    Text("Saved packages")
                    Spacer()
                    Text("\(library.apps.count)")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }

            settingsSection("SIGNING IDENTITY") {
                HStack(spacing: 10) {
                    Image(systemName: certificates.hasIdentity ? "checkmark.seal.fill" : "doc.badge.plus")
                        .font(.title2)
                        .foregroundStyle(certificates.hasIdentity ? .green : .secondary)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(certificates.hasIdentity ? "Certificate imported" : "No .p12 certificate")
                            .font(.headline)
                        Text(certificates.identitySummary ?? "Import a PKCS#12 signing identity.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                Button {
                    showingCertificateImporter = true
                } label: {
                    Label(certificates.hasIdentity ? "Replace .p12 certificate" : "Import .p12 certificate", systemImage: "square.and.arrow.down")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)

                if certificates.hasIdentity {
                    Button(role: .destructive) {
                        certificates.removeIdentity()
                    } label: {
                        Label("Remove signing identity", systemImage: "trash")
                    }
                }

                Text("The .p12 file is validated and stored in the iOS Keychain. Its password is used only for validation and is not saved. A signing certificate is not a JIT entitlement and cannot enable JIT by itself.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            settingsSection("JIT & EXECUTION") {
                HStack {
                    Label("JIT status", systemImage: "bolt.fill")
                    Spacer()
                    Text("Not activated")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                Text("JIT activation requires a compatible external developer workflow or helper and the appropriate device authorization. Certificate import alone does not activate it. Android app execution is still under development.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            settingsSection("ABOUT") {
                settingsRow("App version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0", icon: "info.circle")
                settingsRow("Platform", value: "iPadOS", icon: "ipad")
                settingsRow("Package formats", value: "APK · XAPK · APKM · APKS", icon: "doc.zipper")
            }
        }
    }

    private func settingsSection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.48))
            VStack(alignment: .leading, spacing: 13, content: content)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(white: 0.12), in: RoundedRectangle(cornerRadius: 18))
        }
    }

    private func settingsRow(_ title: String, value: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(.secondary).frame(width: 24)
            Text(title)
            Spacer()
            Text(value).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    private var addAppSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Import an app").font(.title2.bold())
            Text("Choose where this package is intended to be used. It will be saved locally either way.")
                .font(.subheadline).foregroundStyle(.secondary)
            modeCard(title: "Translation Layer", subtitle: "For a future direct compatibility runtime.", icon: "bolt.fill", tint: .cyan, mode: .translation)
            modeCard(title: "Android", subtitle: "For the planned Android virtual machine.", icon: "device.phone", tint: .blue, mode: .android)
            Button("Cancel") { showingAddApp = false }
                .frame(maxWidth: .infinity).padding(.top, 4)
        }
        .padding(22)
        .background(Color(uiColor: .systemBackground))
    }

    private func modeCard(title: String, subtitle: String, icon: String, tint: Color, mode: APKInstallMode) -> some View {
        Button {
            selectedInstallMode = mode
            shouldPresentPackageImporter = true
            showingAddApp = false
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(tint)
                    .frame(width: 46, height: 46)
                    .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
            }
            .padding(13)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var addSourceSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add source").font(.title2.bold())
            TextField("Source name", text: $newSourceName)
                .textFieldStyle(.roundedBorder)
            TextField("https://example.com/repository.json", text: $newSourceURL)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Save source") {
                do {
                    try library.addSource(name: newSourceName, url: newSourceURL)
                    newSourceName = ""
                    newSourceURL = ""
                    showingAddSource = false
                } catch {
                    alertTitle = "Invalid source"
                    alertMessage = error.localizedDescription
                    showingAlert = true
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(newSourceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || newSourceURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Button("Cancel") { showingAddSource = false }
                .frame(maxWidth: .infinity)
        }
        .padding(22)
    }

    private var certificatePasswordSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Unlock signing certificate").font(.title2.bold())
            Text("Enter the password for this .p12 file. It will not be stored.")
                .font(.subheadline).foregroundStyle(.secondary)
            SecureField("Certificate password", text: $certificatePassword)
                .textFieldStyle(.roundedBorder)
            Button("Import certificate") {
                guard let data = pendingCertificateData else { return }
                do {
                    try certificates.importIdentity(data: data, password: certificatePassword)
                    pendingCertificateData = nil
                    certificatePassword = ""
                    showingCertificatePassword = false
                    alertTitle = "Certificate imported"
                    alertMessage = "The signing identity was validated and saved in the iOS Keychain. It does not activate JIT."
                    showingAlert = true
                } catch {
                    alertTitle = "Certificate import failed"
                    alertMessage = error.localizedDescription
                    showingAlert = true
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(pendingCertificateData == nil)
            Button("Cancel", role: .cancel) {
                pendingCertificateData = nil
                certificatePassword = ""
                showingCertificatePassword = false
            }
            .frame(maxWidth: .infinity)
        }
        .padding(22)
    }

    private func handlePackageImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard !urls.isEmpty else {
                library.report("No file was selected. Choose an APK, XAPK, APKM or APKS file and tap Open.")
                return
            }
            library.importFiles(urls, mode: selectedInstallMode)
        case .failure(let error):
            library.report(error.localizedDescription)
        }
    }

    private func handleCertificateSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            guard url.pathExtension.lowercased() == "p12" else {
                alertTitle = "Unsupported certificate file"
                alertMessage = "Choose a .p12 PKCS#12 signing identity."
                showingAlert = true
                return
            }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                pendingCertificateData = try Data(contentsOf: url)
                certificatePassword = ""
                showingCertificatePassword = true
            } catch {
                alertTitle = "Could not read certificate"
                alertMessage = error.localizedDescription
                showingAlert = true
            }
        case .failure(let error):
            alertTitle = "Certificate selection failed"
            alertMessage = error.localizedDescription
            showingAlert = true
        }
    }
}

private enum AppTab: String, CaseIterable, Identifiable {
    case sources, apps, settings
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
    var sha256: String?

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
    }
}

struct PackageSource: Identifiable, Codable {
    var id: UUID
    var name: String
    var url: String
}

@MainActor
final class APKLibraryStore: ObservableObject {
    @Published private(set) var apps: [APKApp] = []
    @Published private(set) var sources: [PackageSource] = []
    @Published var showingError = false
    @Published var errorMessage = ""

    private let fileManager = FileManager.default
    private let folderName = "ImportedPackages"
    private let indexName = "library.json"
    private let sourcesKey = "pocketPackageSources"

    init() {
        load()
        loadSources()
    }

    private var folderURL: URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent(folderName, isDirectory: true)
    }

    private var indexURL: URL { folderURL.appendingPathComponent(indexName) }

    func fileURL(for app: APKApp) -> URL {
        folderURL.appendingPathComponent(app.storedFilename)
    }

    func filteredSources(_ query: String) -> [PackageSource] {
        guard !query.isEmpty else { return sources }
        return sources.filter {
            $0.name.localizedCaseInsensitiveContains(query) || $0.url.localizedCaseInsensitiveContains(query)
        }
    }

    func addSource(name: String, url rawURL: String) throws {
        let trimmed = rawURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              ["https", "http"].contains(url.scheme?.lowercased() ?? ""),
              url.host != nil else {
            throw LibraryError.invalidSourceURL
        }
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sources.contains(where: { $0.url.caseInsensitiveCompare(url.absoluteString) == .orderedSame }) else {
            throw LibraryError.duplicateSource
        }
        sources.insert(PackageSource(id: UUID(), name: cleanName, url: url.absoluteString), at: 0)
        saveSources()
    }

    func removeSource(_ source: PackageSource) {
        sources.removeAll { $0.id == source.id }
        saveSources()
    }

    func importFiles(_ urls: [URL], mode: APKInstallMode) {
        do {
            try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true)
            var added = 0
            var duplicates = 0

            for source in urls {
                let access = source.startAccessingSecurityScopedResource()
                defer { if access { source.stopAccessingSecurityScopedResource() } }

                let ext = source.pathExtension.lowercased()
                guard ["apk", "xapk", "apkm", "apks"].contains(ext) else {
                    throw LibraryError.unsupportedFile(source.lastPathComponent)
                }

                let id = UUID()
                let safeName = source.lastPathComponent.replacingOccurrences(of: "/", with: "_")
                let storedName = "\(id.uuidString)-\(safeName)"
                let destination = folderURL.appendingPathComponent(storedName)

                // Files/iCloud providers require coordinated reads while the security-scoped
                // URL is open. Copy first, then hash the app-owned copy (not the provider URL).
                var coordinationError: NSError?
                var copyError: Error?
                let coordinator = NSFileCoordinator(filePresenter: nil)
                coordinator.coordinate(readingItemAt: source, options: [], error: &coordinationError) { readableURL in
                    do {
                        try fileManager.copyItem(at: readableURL, to: destination)
                    } catch {
                        copyError = error
                    }
                }
                if let copyError {
                    throw copyError
                }
                if let coordinationError {
                    try? fileManager.removeItem(at: destination)
                    throw coordinationError
                }

                let digest: String
                do {
                    digest = try Self.sha256(of: destination)
                } catch {
                    try? fileManager.removeItem(at: destination)
                    throw error
                }
                if apps.contains(where: { $0.sha256 == digest }) {
                    try? fileManager.removeItem(at: destination)
                    duplicates += 1
                    continue
                }

                let values = try destination.resourceValues(forKeys: [.fileSizeKey])
                let app = APKApp(
                    id: id,
                    name: source.deletingPathExtension().lastPathComponent,
                    originalFilename: source.lastPathComponent,
                    storedFilename: storedName,
                    fileExtension: ext,
                    byteCount: Int64(values.fileSize ?? 0),
                    mode: mode,
                    importedAt: Date(),
                    sha256: digest
                )
                apps.insert(app, at: 0)
                try save()
                added += 1
            }

            if added == 0 && duplicates > 0 {
                report("These package files are already saved in your library. No second copy was created.")
            } else if added > 0 && duplicates > 0 {
                report("Saved \(added) package(s). Skipped \(duplicates) duplicate file(s).")
            }
        } catch {
            report(error.localizedDescription)
        }
    }

    func remove(_ app: APKApp) {
        try? fileManager.removeItem(at: fileURL(for: app))
        apps.removeAll { $0.id == app.id }
        do { try save() } catch { report(error.localizedDescription) }
    }

    func report(_ message: String) {
        errorMessage = message
        showingError = true
    }

    func clearError() {
        showingError = false
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([APKApp].self, from: data) else { return }
        apps = decoded.filter { fileManager.fileExists(atPath: folderURL.appendingPathComponent($0.storedFilename).path) }
        var migrated = false
        for index in apps.indices where apps[index].sha256 == nil {
            if let digest = try? Self.sha256(of: fileURL(for: apps[index])) {
                apps[index].sha256 = digest
                migrated = true
            }
        }
        if migrated { try? save() }
    }

    private func save() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(apps).write(to: indexURL, options: .atomic)
    }

    private func loadSources() {
        guard let data = UserDefaults.standard.data(forKey: sourcesKey),
              let decoded = try? JSONDecoder().decode([PackageSource].self, from: data) else { return }
        sources = decoded
    }

    private func saveSources() {
        guard let data = try? JSONEncoder().encode(sources) else { return }
        UserDefaults.standard.set(data, forKey: sourcesKey)
    }

    private static func sha256(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let chunk = try handle.read(upToCount: 1024 * 1024) ?? Data()
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private enum LibraryError: LocalizedError {
        case unsupportedFile(String)
        case invalidSourceURL
        case duplicateSource

        var errorDescription: String? {
            switch self {
            case .unsupportedFile(let name):
                return "Unsupported package: \(name). Choose APK, XAPK, APKM or APKS."
            case .invalidSourceURL:
                return "Enter a valid HTTP or HTTPS source URL."
            case .duplicateSource:
                return "That source URL is already saved."
            }
        }
    }
}

@MainActor
final class SigningIdentityStore: ObservableObject {
    @Published private(set) var hasIdentity = false
    @Published private(set) var identitySummary: String?

    private let service = "com.princexd.pocketemulator.signing-identity"
    private let account = "imported-pkcs12"

    init() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: false
        ]
        hasIdentity = SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess
        identitySummary = UserDefaults.standard.string(forKey: "pocketSigningIdentitySummary")
    }

    func importIdentity(data: Data, password: String) throws {
        var imported: CFArray?
        let options = [kSecImportExportPassphrase as String: password] as CFDictionary
        let status = SecPKCS12Import(data as CFData, options, &imported)
        guard status == errSecSuccess,
              let items = imported as? [[String: Any]],
              let first = items.first,
              let identityObject = first[kSecImportItemIdentity as String] else {
            throw CertificateError.invalidOrWrongPassword(status)
        }
        let identityReference = identityObject as! CFTypeRef
        guard CFGetTypeID(identityReference) == SecIdentityGetTypeID() else {
            throw CertificateError.invalidOrWrongPassword(errSecDecode)
        }
        let identity = unsafeBitCast(identityReference, to: SecIdentity.self)

        var certificate: SecCertificate?
        guard SecIdentityCopyCertificate(identity, &certificate) == errSecSuccess,
              let certificate else {
            throw CertificateError.certificateMissing
        }
        let summary = SecCertificateCopySubjectSummary(certificate) as String? ?? "Imported signing identity"

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let updateAttributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        var saveStatus = SecItemUpdate(query as CFDictionary, updateAttributes as CFDictionary)
        if saveStatus == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            saveStatus = SecItemAdd(add as CFDictionary, nil)
        }
        guard saveStatus == errSecSuccess else {
            throw CertificateError.keychainFailure(saveStatus)
        }

        identitySummary = summary
        UserDefaults.standard.set(summary, forKey: "pocketSigningIdentitySummary")
        hasIdentity = true
    }

    func removeIdentity() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        UserDefaults.standard.removeObject(forKey: "pocketSigningIdentitySummary")
        identitySummary = nil
        hasIdentity = false
    }

    private enum CertificateError: LocalizedError {
        case invalidOrWrongPassword(OSStatus)
        case certificateMissing
        case keychainFailure(OSStatus)

        var errorDescription: String? {
            switch self {
            case .invalidOrWrongPassword(let status):
                return "The .p12 file could not be validated. Check that it is a PKCS#12 signing identity and that the password is correct. (Security status: \(status))"
            case .certificateMissing:
                return "The imported .p12 file does not contain a usable signing certificate."
            case .keychainFailure(let status):
                return "The signing identity could not be saved to Keychain. (Security status: \(status))"
            }
        }
    }
}
