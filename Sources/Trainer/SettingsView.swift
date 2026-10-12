import SwiftUI
import UniformTypeIdentifiers
import TrainerCore
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText] }
    var bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws { bytes = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: bytes) }
}
struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var exporting = false
    @State private var importing = false
    @State private var confirmation = false
    @State private var document = BackupDocument(bytes: Data())
    @State private var type: UTType = .json
    @State private var pending: TrainerData?
    @State private var result: String?
    var body: some View {
        Form {
            Section("Make it yours") {
                Picker("Weight unit", selection: Binding(get: { model.data.preferences.unit }, set: { value in model.edit { $0.preferences.unit = value } })) { ForEach(WeightUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                Picker("Body illustration", selection: Binding(get: { model.data.preferences.illustration }, set: { value in model.edit { $0.preferences.illustration = value } })) { Text("Broad").tag("Broad"); Text("Narrow").tag("Narrow") }
                Text("Illustration changes proportions only, not recovery assumptions.").font(.caption)
                NavigationLink("Available equipment") {
                    Form { ForEach(["Barbell", "Dumbbell", "Cable", "Machine", "Bodyweight"], id: \.self) { equipment in Toggle(equipment, isOn: Binding(get: { model.data.preferences.equipment.contains(equipment) }, set: { value in model.edit { data in if value { data.preferences.equipment.append(equipment) } else { data.preferences.equipment.removeAll { $0 == equipment } } } })) } }.navigationTitle("Equipment")
                }
            }
            Section("Exercise library") { NavigationLink("Manage custom exercises") { CustomLibraryView() } }
            Section("Rest alerts") {
                if model.data.preferences.notifications { Button("Disable timer notifications") { model.edit { $0.preferences.notifications = false }; model.cancelNotification() } }
                else { Button("Enable timer notifications") { model.enableNotifications() } }
                Text("Timers use saved deadlines and remain correct after locking. Audible alerts depend on iPhone notification and Focus settings.").font(.footnote)
            }
            Section("Your data") {
                Label("Local only", systemImage: "iphone")
                Text("Stored on this iPhone. Cloud sync is not connected or implemented in this build.").font(.footnote)
                Button(model.loadFailed ? "Export unreadable original for recovery" : "Export full JSON backup") { export(csv: false) }
                Button("Export workout CSV") { export(csv: true) }.disabled(model.loadFailed)
                Button("Import JSON backup") { importing = true }
                if let result { Text(result).font(.footnote) }
                Text("Files exports are manual backups, not automatic sync. Keep a backup before reinstalling or changing signing identity.").font(.footnote)
            }
            Section("About Trainer") {
                LabeledContent("Data schema", value: "1")
                LabeledContent("Recovery model", value: Recovery.modelVersion)
                Text("No account, analytics, subscription or network connection is needed. Technique notes and deterministic guidance are available offline.").font(.footnote)
            }
        }.navigationTitle("Settings")
            .fileExporter(isPresented: $exporting, document: document, contentType: type, defaultFilename: "Trainer-\(Date.now.formatted(.iso8601.year().month().day()))") { outcome in switch outcome { case .success: result = "Export saved."; case .failure(let error): model.error = error.localizedDescription } }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { outcome in
                do {
                    let url = try outcome.get(); let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }
                    pending = try Backup.decode(Data(contentsOf: url)); confirmation = true
                } catch { model.error = error.localizedDescription }
            }
            .confirmationDialog("Import \(pending?.workouts.count ?? 0) workouts, \(pending?.routines.count ?? 0) routines and \(pending?.checkIns.count ?? 0) check-ins? An empty store is restored in full. Existing records are merged only when they do not conflict.", isPresented: $confirmation, titleVisibility: .visible) { Button("Import validated backup") { if let pending { model.restore(pending); if model.error == nil { result = "Backup imported and saved locally." } }; pending = nil }; Button("Cancel", role: .cancel) { pending = nil } }
    }
    func export(csv: Bool) {
        do { type = csv ? .commaSeparatedText : .json; document = BackupDocument(bytes: csv ? Data(Backup.csv(model.data).utf8) : try model.backupBytes()); exporting = true }
        catch { model.error = error.localizedDescription }
    }
}
