import SwiftUI
import SwiftData

struct StartSessionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutTemplate.createdAt, order: .reverse) private var allTemplates: [WorkoutTemplate]
    
    private var templates: [WorkoutTemplate] {
        // Deduplicate by persistentModelID
        var seen = Set<PersistentIdentifier>()
        return allTemplates.filter { template in
            let id = template.persistentModelID
            if seen.contains(id) {
                return false
            }
            seen.insert(id)
            return true
        }
    }

    let date: Date
    @State private var title: String = ""
    @State private var selectedMode: SessionMode = .new

    // For navigation after creating
    @State private var createdSession: Session?
    
    enum SessionMode {
        case new
        case template
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Create From") {
                    Picker("Mode", selection: $selectedMode) {
                        Text("New Workout").tag(SessionMode.new)
                        Text("Template").tag(SessionMode.template)
                    }
                    .pickerStyle(.segmented)
                }
                
                if selectedMode == .new {
                    Section("Session") {
                        TextField("Title (e.g., Upper, Lower, Pull)", text: $title)
                        Text(date.formatted(date: .long, time: .omitted))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section("Select Template") {
                        if templates.isEmpty {
                            Text("No templates available. Create a workout and save it as a template first.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(templates) { template in
                                Button(action: {
                                    createSessionFromTemplate(template)
                                }) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(template.name)
                                                .font(.headline)
                                            if let instances = template.exerciseInstances, !instances.isEmpty {
                                                Text("\(instances.count) exercise\(instances.count == 1 ? "" : "s")")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        Spacer()
                                    }
                                }
                            }
                        }
                    }
                }

                if let session = createdSession {
                    Section {
                        NavigationLink("Continue to Session", destination: SessionDetailView(session: session))
                    }
                }
            }
            .navigationTitle("Add Workout")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                if selectedMode == .new {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(createdSession == nil ? "Save" : "Done") {
                            if createdSession == nil {
                                createNewSession()
                            } else {
                                dismiss()
                            }
                        }
                    }
                }
            }
        }
    }
    
    private func createNewSession() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let session = Session(date: date,
                              title: trimmed.isEmpty ? "Workout" : trimmed,
                              startTime: Date())
        modelContext.insert(session)
        createdSession = session
    }
    
    private func createSessionFromTemplate(_ template: WorkoutTemplate) {
        let session = Session(date: date,
                              title: template.name,
                              startTime: Date())
        modelContext.insert(session)
        
        // Copy exercise instances from template to session
        let orderedInstances = (template.exerciseInstances ?? []).sorted { $0.orderIndex < $1.orderIndex }
        
        for (index, templateInstance) in orderedInstances.enumerated() {
            guard let exercise = templateInstance.exercise else { continue }
            
            let instance = ExerciseInstance(
                session: session,
                exercise: exercise,
                orderIndex: index,
                notes: templateInstance.notes
            )
            session.exerciseInstances?.append(instance)
            modelContext.insert(instance)
            
            // Copy sets structure with target values
            let orderedSets = (templateInstance.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
            for (setIndex, templateSet) in orderedSets.enumerated() {
                let set = SetEntry(exerciseInstance: instance, orderIndex: setIndex)
                set.weight = templateSet.targetWeight
                set.reps = templateSet.targetReps
                set.rpe = templateSet.targetRPE
                instance.sets?.append(set)
                modelContext.insert(set)
            }
        }
        
        createdSession = session
    }
}
