import ClipbookKit
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.settingsTab) {
            ForEach(SettingsTab.allCases) { tab in
                Form {
                    switch tab {
                    case .general: GeneralSettings()
                    case .appearance: AppearanceSettings()
                    }
                }
                .formStyle(.grouped)
                .fitsContent()
                .frame(width: 520)
                .tabItem { Label(tab.title, systemImage: tab.symbol) }
                .tag(tab)
            }
        }
        .noInitialFocus()
    }
}

enum SettingsTab: String, CaseIterable, Identifiable {
    case general, appearance
    var id: String { rawValue }
    var title: String { self == .general ? "General" : "Appearance" }
    var symbol: String { self == .general ? "gearshape" : "paintpalette" }
}

private struct GeneralSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Section("Library") {
            LabeledContent("Folder") {
                Text(model.libraryFolder?.path ?? "No folder selected")
                    .lineLimit(2)
                    .foregroundStyle(.secondary)
            }
            Button("Choose Library Folder…") { model.chooseLibraryFolder() }
            Button("Refresh Library") { model.refreshLibrary() }
                .disabled(model.libraryFolder == nil)
        }
        Section("Storage") {
            LabeledContent("Clip data") {
                Text(Store.url.path)
                    .lineLimit(2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
