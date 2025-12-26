import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var settings = AppSettings.shared
    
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
        }
    }
}

