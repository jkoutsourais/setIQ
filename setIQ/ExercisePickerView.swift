import SwiftUI
import SwiftData

struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var searchText: String = ""
    @State private var selectedIDs: Set<PersistentIdentifier> = []
    @State private var showingNewExercise: Bool = false
    @State private var selectedMovement: String? = nil
    @State private var selectedMuscle: String? = nil

    // For auto-scroll after creation
    @State private var pendingScrollToID: PersistentIdentifier?

    let onAdd: ([Exercise]) -> Void

    private let movementOptions = ["squat", "hinge", "push", "pull", "carry", "core"]
    
    private var availableMuscles: [String] {
        var muscles = Set<String>()
        for exercise in exercises {
            muscles.formUnion(exercise.primary)
            muscles.formUnion(exercise.secondary)
        }
        return Array(muscles).sorted()
    }

    private var filtered: [Exercise] {
        // Deduplicate by name (case-insensitive) - keep the first occurrence
        // This ensures only one exercise per name appears, even if duplicates exist in DB
        var seenNames = Set<String>()
        var uniqueExercises: [Exercise] = []
        
        for exercise in exercises {
            let nameKey = exercise.name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if !nameKey.isEmpty && !seenNames.contains(nameKey) {
                seenNames.insert(nameKey)
                uniqueExercises.append(exercise)
            }
        }
        
        // Filter by movement type
        if let movement = selectedMovement {
            uniqueExercises = uniqueExercises.filter { $0.movements.contains(movement) }
        }
        
        // Filter by muscle
        if let muscle = selectedMuscle {
            uniqueExercises = uniqueExercises.filter { 
                $0.primary.contains(muscle) || $0.secondary.contains(muscle)
            }
        }
        
        // Filter by search text
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !q.isEmpty {
            uniqueExercises = uniqueExercises.filter { $0.name.localizedCaseInsensitiveContains(q) }
        }
        
        return uniqueExercises
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    Section {
                        Button("New Exercise") {
                            showingNewExercise = true
                        }
                    }
                    
                    Section("Filters") {
                        Picker("Movement Type", selection: $selectedMovement) {
                            Text("All").tag(String?.none)
                            ForEach(movementOptions, id: \.self) { movement in
                                Text(movement.capitalized).tag(String?.some(movement))
                            }
                        }
                        .pickerStyle(.menu)
                        
                        if !availableMuscles.isEmpty {
                            Picker("Muscle", selection: $selectedMuscle) {
                                Text("All").tag(String?.none)
                                ForEach(availableMuscles, id: \.self) { muscle in
                                    Text(muscle.capitalized).tag(String?.some(muscle))
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }

                    Section {
                        ForEach(filtered) { ex in
                            let id = ex.persistentModelID
                            HStack {
                                Text(ex.name)
                                Spacer()
                                if selectedIDs.contains(id) {
                                    Image(systemName: "checkmark")
                                }
                            }
                            .id(id) // enables scrollTo
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if selectedIDs.contains(id) {
                                    selectedIDs.remove(id)
                                } else {
                                    selectedIDs.insert(id)
                                }
                            }
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search exercises")
                .navigationTitle("Add Exercises")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            // Get unique exercises from filtered list (already deduplicated by name)
                            let chosen = filtered.filter { selectedIDs.contains($0.persistentModelID) }
                            onAdd(chosen)
                            dismiss()
                        }
                        .disabled(selectedIDs.isEmpty)
                    }
                }
                .sheet(isPresented: $showingNewExercise) {
                    NewExerciseView { created in
                        // Make sure it’s visible (clear search so it appears in list)
                        searchText = ""

                        // Auto-select
                        let newID = created.persistentModelID
                        selectedIDs.insert(newID)

                        // Scroll after the List updates
                        pendingScrollToID = newID
                    }
                }
                .onChange(of: pendingScrollToID) { _, newID in
                    guard let newID else { return }
                    // Defer to next run loop so the list has refreshed from SwiftData
                    DispatchQueue.main.async {
                        proxy.scrollTo(newID, anchor: .center)
                        pendingScrollToID = nil
                    }
                }
            }
        }
    }
}
