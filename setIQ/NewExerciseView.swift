import SwiftUI
import SwiftData

struct NewExerciseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name: String = ""
    @State private var selectedMovements: Set<String> = []
    @State private var equipment: String = "barbell"
    @State private var selectedPrimaryMuscles: Set<String> = []
    @State private var selectedSecondaryMuscles: Set<String> = []
    @State private var duplicateError: String? = nil

    private let movementOptions = ["squat", "hinge", "push", "pull", "carry", "core"]
    private let equipmentOptions = ["barbell", "dumbbell", "machine", "cable", "bodyweight", "kettlebell", "other"]
    
    private let muscleOptions = [
        // Upper Body
        "chest", "pectorals", "anterior deltoids", "lateral deltoids", "posterior deltoids",
        "triceps", "biceps", "brachialis", "forearms", "lats", "latissimus dorsi",
        "rhomboids", "middle traps", "upper traps", "lower traps", "teres major", "teres minor",
        "infraspinatus", "supraspinatus", "subscapularis", "rotator cuff",
        // Core
        "rectus abdominis", "abs", "obliques", "transverse abdominis", "erector spinae",
        "lower back", "serratus anterior",
        // Lower Body
        "quadriceps", "quads", "vastus lateralis", "vastus medialis", "vastus intermedius",
        "rectus femoris", "hamstrings", "biceps femoris", "semitendinosus", "semimembranosus",
        "glutes", "gluteus maximus", "gluteus medius", "gluteus minimus",
        "calves", "gastrocnemius", "soleus", "tibialis anterior", "hip flexors",
        "adductors", "abductors", "hip abductors"
    ]

    let onCreated: (Exercise) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Exercise name", text: $name)
                        .textInputAutocapitalization(.words)
                        .onChange(of: name) { _, _ in
                            // Clear error when user types
                            duplicateError = nil
                        }
                    
                    if let error = duplicateError {
                        Text(error)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }

                Section("Classification") {
                    Picker("Equipment", selection: $equipment) {
                        ForEach(equipmentOptions, id: \.self) { Text($0) }
                    }
                    
                    NavigationLink {
                        MultiSelectView(
                            title: "Movement Types",
                            options: movementOptions,
                            selectedItems: $selectedMovements
                        )
                    } label: {
                        HStack {
                            Text("Movement Types")
                            Spacer()
                            if selectedMovements.isEmpty {
                                Text("None selected")
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("\(selectedMovements.count) selected")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Muscles") {
                    NavigationLink {
                        MultiSelectMuscleView(
                            title: "Primary Muscles",
                            options: muscleOptions.sorted(),
                            selectedItems: Binding(
                                get: { selectedPrimaryMuscles },
                                set: { newValue in
                                    selectedPrimaryMuscles = newValue
                                    // Remove any newly selected primary muscles from secondary
                                    selectedSecondaryMuscles = selectedSecondaryMuscles.filter { !newValue.contains($0) }
                                }
                            ),
                            excludedItems: []
                        )
                    } label: {
                        HStack {
                            Text("Primary Muscles")
                            Spacer()
                            if selectedPrimaryMuscles.isEmpty {
                                Text("None selected")
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("\(selectedPrimaryMuscles.count) selected")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    
                    NavigationLink {
                        MultiSelectMuscleView(
                            title: "Secondary Muscles",
                            options: muscleOptions.sorted(),
                            selectedItems: $selectedSecondaryMuscles,
                            excludedItems: selectedPrimaryMuscles
                        )
                    } label: {
                        HStack {
                            Text("Secondary Muscles")
                            Spacer()
                            if selectedSecondaryMuscles.isEmpty {
                                Text("None selected")
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("\(selectedSecondaryMuscles.count) selected")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Exercise")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedName.isEmpty else {
            return
        }
        
        // Check if exercise with this name already exists (case-insensitive)
        // Note: SwiftData predicates don't support .lowercased(), so we fetch and filter in Swift
        let nameKey = trimmedName.lowercased()
        let descriptor = FetchDescriptor<Exercise>()
        
        if let allExercises = try? modelContext.fetch(descriptor),
           let existing = allExercises.first(where: { $0.name.lowercased() == nameKey }) {
            // Exercise already exists - show error briefly, then return existing and dismiss
            duplicateError = "An exercise named \"\(existing.name)\" already exists."
            // Still call onCreated with existing exercise so it can be selected
            onCreated(existing)
            // Dismiss after a brief delay to show the error
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                dismiss()
            }
            return
        }
        
        // No duplicate found - create new exercise
        let movementsArray = Array(selectedMovements).sorted()
        let primaryArray = Array(selectedPrimaryMuscles).sorted()
        let secondaryArray = Array(selectedSecondaryMuscles).sorted()

        let ex = Exercise(
            name: trimmedName,
            movements: movementsArray.isEmpty ? [movementOptions.first ?? "push"] : movementsArray,
            equipment: equipment,
            primary: primaryArray,
            secondary: secondaryArray
        )

        modelContext.insert(ex)
        onCreated(ex)
        dismiss()
    }
}
