// SPDX-License-Identifier: GPL-2.0-only
import AppKit
import SwiftUI

private enum KitTool {
    static func run(_ name: String, _ arguments: [String]) throws -> (status: Int32, output: String) {
        guard let resources = Bundle.main.resourceURL else { throw CocoaError(.fileNoSuchFile) }
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [resources.appendingPathComponent(name).path] + arguments
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        return (process.terminationStatus, output)
    }
}

@main
enum InstallerLauncher {
    @MainActor static func main() {
        let arguments = Array(CommandLine.arguments.dropFirst())
        if arguments == ["--version"] {
            print(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "m1n1x")
            return
        }
        if arguments.first == "--preflight" {
            guard (2...3).contains(arguments.count) else {
                fputs("Usage: m1n1x-installer --preflight /path/to/kit [GB]\n", stderr)
                exit(2)
            }
            do {
                let result = try KitTool.run("preflight.command", ["--kit"] + arguments.dropFirst())
                print(result.output, terminator: "")
                exit(result.status)
            } catch {
                fputs(error.localizedDescription + "\n", stderr)
                exit(1)
            }
        }
        if let resources = Bundle.main.resourceURL {
            InstallerTheme.registerFonts(resources: resources)
        }
        InstallerWindow.main()
    }
}

private struct InstallerWindow: App {
    var body: some Scene {
        Window("Install m1n1x", id: "installer") {
            InstallerView()
                .frame(width: 780, height: 530)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .help) {
                Link("Installation guide", destination: InstallerView.guide)
            }
        }
    }
}

private struct InstallerView: View {
    static let guide = URL(string: "https://github.com/a-rustacean/m1n1x/blob/main/docs/GUIDE.md")!
    @StateObject private var model = InstallerModel()

    var body: some View {
        VStack(spacing: 0) {
            InstallerTitleBar()
            HStack(spacing: 0) {
                sidebar
                VStack(alignment: .leading, spacing: 18) {
                    if model.handedOff {
                        Text("Continue in Terminal").font(InstallerTheme.font(26, .semibold))
                        Text("Follow the Terminal prompts to resize macOS, install NixOS and prepare the boot stub. The installer will tell you when to shut down and authorize the stub in Recovery.")
                        Link("Boot authorization instructions", destination: Self.guide)
                    } else if let kit = model.kit {
                        Text("Review your installation").font(InstallerTheme.font(26, .semibold))
                        Text(kit.path).font(InstallerTheme.mono(12)).lineLimit(1).truncationMode(.middle)
                            .foregroundStyle(InstallerTheme.muted).textSelection(.enabled)
                        HStack {
                            Text("Space for NixOS (GB)")
                            TextField("60", text: $model.size)
                                .frame(width: 72).accessibilityLabel("Space for NixOS in GB")
                                .disabled(model.activity != nil)
                                .onChange(of: model.size) { model.canInstall = false; model.report = "" }
                            PillButton(title: "Run checks", primary: !model.canInstall) { model.preflight(kit) }
                                .disabled(model.activity != nil || !model.validSize)
                        }
                        Toggle("I’ve backed up this Mac", isOn: $model.backedUp)
                    } else {
                        Text("Install NixOS alongside macOS").font(InstallerTheme.font(26, .semibold))
                        Text("Download the release kit for this Mac or choose a trusted kit you built.")
                        HStack(spacing: 12) {
                            PillButton(title: "Download kit", primary: true, action: model.download)
                            PillButton(title: "Choose kit…", action: model.choose)
                        }.disabled(model.activity != nil)
                    }
                    if let activity = model.activity {
                        HStack(spacing: 12) {
                            ProgressView().controlSize(.small)
                            Text(activity).foregroundStyle(InstallerTheme.muted)
                        }
                    }
                    if !model.report.isEmpty {
                        ScrollView {
                            Text(model.report).font(InstallerTheme.mono(12)).textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                        }
                        .background(InstallerTheme.surface, in: RoundedRectangle(cornerRadius: 8))
                    } else {
                        Spacer(minLength: 0)
                    }
                    HStack {
                        if model.kit != nil && !model.handedOff {
                            PillButton(title: "Change kit") { model.reset() }.disabled(model.activity != nil)
                        }
                        Spacer()
                        if let kit = model.kit, !model.handedOff {
                            PillButton(title: "Continue in Terminal", primary: true) { model.launchInstaller(kit) }
                                .disabled(!model.canInstall || !model.backedUp || model.activity != nil)
                        }
                    }
                }.padding(32).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .background(.white).foregroundStyle(InstallerTheme.ink).font(InstallerTheme.font(14))
        .tint(InstallerTheme.accent).preferredColorScheme(.light)
        .ignoresSafeArea(edges: .top)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("m1n1x").font(InstallerTheme.font(20, .semibold)).padding(.bottom, 8)
            ForEach(Array(["Installer kit", "Review", "Install"].enumerated()), id: \.offset) { index, title in
                Label(title, systemImage: index < model.step ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(index <= model.step ? InstallerTheme.accent : InstallerTheme.muted)
            }
            Spacer()
            Link("Installation guide", destination: Self.guide)
        }
        .padding(24).frame(width: 190, alignment: .leading)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(InstallerTheme.surface)
    }
}

@MainActor private final class InstallerModel: ObservableObject {
    @Published var kit: URL?
    @Published var size = "60"
    @Published private(set) var activity: String?
    @Published var report = ""
    @Published var canInstall = false
    @Published var backedUp = false
    @Published private(set) var handedOff = false

    var step: Int { handedOff ? 2 : kit == nil ? 0 : 1 }

    var validSize: Bool {
        size.range(of: "^[1-9][0-9]{0,3}$", options: .regularExpression) != nil
    }

    func reset() {
        kit = nil
        canInstall = false
        backedUp = false
        handedOff = false
        report = ""
    }

    func choose() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.message = "Choose the extracted installer kit folder."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        reset()
        kit = url.resolvingSymlinksInPath()
    }

    func download() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = "Save Kit Here"
        panel.message = "Choose where to save the extracted installer kit."
        guard panel.runModal() == .OK, let parent = panel.url else { return }
        let destination = parent.appendingPathComponent("m1n1x-kit-" + UUID().uuidString.prefix(8))
        run("Downloading the installer kit…", "download-kit.sh", ["--download-only", destination.path]) { result in
            if result.status == 0 { self.kit = destination }
        }
    }

    func preflight(_ kit: URL) {
        canInstall = false
        run("Checking this Mac and verifying the kit…", "preflight.command", ["--kit", kit.path, size]) { result in
            self.canInstall = result.status == 0
        }
    }

    private func run(_ message: String, _ script: String, _ arguments: [String],
                     completion: @escaping ((status: Int32, output: String)) -> Void) {
        activity = message
        report = ""
        Task { @MainActor in
            defer { activity = nil }
            do {
                let result = try await Task.detached(priority: .userInitiated) { try KitTool.run(script, arguments) }.value
                report = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
                completion(result)
            } catch {
                report = error.localizedDescription
            }
        }
    }

    func launchInstaller(_ kit: URL) {
        let terminal = URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
        let command = kit.appendingPathComponent("Install.command")
        let options = NSWorkspace.OpenConfiguration()
        activity = "Opening Terminal…"
        NSWorkspace.shared.open([command], withApplicationAt: terminal, configuration: options) { [weak self] _, error in
            Task { @MainActor in
                guard let self else { return }
                self.activity = nil
                if let error { self.report += "\n" + error.localizedDescription }
                else { self.handedOff = true }
            }
        }
    }
}
