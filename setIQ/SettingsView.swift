import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @StateObject private var settings = AppSettings.shared
    @State private var exportError: String?
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Units") {
                    Picker("Weight Unit", selection: $settings.weightUnit) {
                        ForEach(WeightUnit.allCases, id: \.self) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                }
                
                Section("Workout Settings") {
                    Toggle("Show RPE Field", isOn: $settings.showRPEField)
                    
                    if settings.showRPEField {
                        Stepper(
                            value: $settings.defaultRPEValue,
                            in: 1.0...10.0,
                            step: 0.5
                        ) {
                            HStack {
                                Text("Default RPE")
                                Spacer()
                                Text(String(format: "%.1f", settings.defaultRPEValue))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                
                Section("Data") {
                    Button("Export Workout Log (CSV)") {
                        exportWorkoutLog()
                    }
                }
                
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0")
                            .foregroundStyle(.secondary)
                    }
                    
                    NavigationLink("Licenses") {
                        LicensesView()
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Export Error", isPresented: Binding(
                get: { exportError != nil },
                set: { if !$0 { exportError = nil } }
            )) {
                Button("OK") { }
            } message: {
                if let error = exportError {
                    Text(error)
                }
            }
        }
    }
    
    private func exportWorkoutLog() {
        do {
            let csvURL = try generateWorkoutLogCSV(modelContext: modelContext, settings: settings)
            presentShareSheet(items: [csvURL])
        } catch {
            exportError = "Failed to export workout log: \(error.localizedDescription)"
        }
    }
}

