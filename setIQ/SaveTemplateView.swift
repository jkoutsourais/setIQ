import SwiftUI
import SwiftData

struct SaveTemplateView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    let session: Session
    @State private var templateName: String = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Template Name") {
                    TextField("e.g., Push Day, Upper Body", text: $templateName)
                        .textInputAutocapitalization(.words)
                }
                
                Section {
                    Text("This will save the exercises and set structure from your current workout as a template.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Save Template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveTemplate()
                    }
                    .disabled(templateName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
    
    private func saveTemplate() {
        let trimmedName = templateName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        let template = WorkoutTemplate(name: trimmedName)
        modelContext.insert(template)
        
        // Copy exercise instances from session to template
        let orderedInstances = (session.exerciseInstances ?? []).sorted { $0.orderIndex < $1.orderIndex }
        
        for (index, instance) in orderedInstances.enumerated() {
            guard let exercise = instance.exercise else { continue }
            
            let templateInstance = TemplateExerciseInstance(
                template: template,
                exercise: exercise,
                orderIndex: index,
                notes: instance.notes
            )
            template.exerciseInstances?.append(templateInstance)
            modelContext.insert(templateInstance)
            
            // Copy sets structure
            let orderedSets = (instance.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
            for (setIndex, set) in orderedSets.enumerated() {
                let templateSet = TemplateSetEntry(
                    exerciseInstance: templateInstance,
                    orderIndex: setIndex,
                    targetWeight: set.weight,
                    targetReps: set.reps,
                    targetRPE: set.rpe
                )
                templateInstance.sets?.append(templateSet)
                modelContext.insert(templateSet)
            }
        }
        
        dismiss()
    }
}

