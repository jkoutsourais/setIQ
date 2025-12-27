import SwiftUI
import SwiftData

struct SessionDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var settings = AppSettings.shared
    @State private var showingPicker: Bool = false
    @State private var showingSaveTemplate: Bool = false
    
    @FocusState private var focusedField: FieldFocus?
    
    enum FieldFocus: Hashable {
        case weight(PersistentIdentifier, PersistentIdentifier)
        case reps(PersistentIdentifier, PersistentIdentifier)
        case rpe(PersistentIdentifier, PersistentIdentifier)
    }

    @Bindable var session: Session

    private var orderedInstances: [ExerciseInstance] {
        (session.exerciseInstances ?? []).sorted { $0.orderIndex < $1.orderIndex }
    }

    var body: some View {
        List {
            headerSection

            if orderedInstances.isEmpty {
                ContentUnavailableView(
                    "No exercises yet",
                    systemImage: "list.bullet.rectangle",
                    description: Text("Tap Add Exercise to build this session.")
                )
                .listRowSeparator(.hidden)
            } else {
                ForEach(orderedInstances) { inst in
                    Section {
                        // Exercise name inside the section container
                        Text(inst.exercise?.name ?? "Unknown Exercise")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .foregroundStyle(.primary)
                            .padding(.vertical, 4)
                        
                        setsEditor(for: inst)

                        Button("Add Set") {
                            addSet(to: inst)
                        }
                    }
                }
                .onDelete(perform: deleteInstances)
                .onMove(perform: moveInstances)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Session")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
            
            // Single keyboard toolbar for all fields
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(action: moveToPreviousField) {
                    Image(systemName: "chevron.left")
                }
                .disabled(focusedField == nil)
                Button(action: moveToNextField) {
                    Image(systemName: "chevron.right")
                }
                .disabled(focusedField == nil)
            }
        }
        .sheet(isPresented: $showingPicker) {
            ExercisePickerView { chosen in
                addExercises(chosen)
            }
        }
        .sheet(isPresented: $showingSaveTemplate) {
            SaveTemplateView(session: session)
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.title)
                            .font(.headline)

                        Text(session.date.formatted(date: .long, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Add Exercise") { showingPicker = true }
                        .buttonStyle(.borderedProminent)
                }
                
                if !orderedInstances.isEmpty {
                    Button("Save as Template") { showingSaveTemplate = true }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: - Sets UI

    @ViewBuilder
    private func setsEditor(for inst: ExerciseInstance) -> some View {
        let sets = (inst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }

        if sets.isEmpty {
            Text("No sets yet.")
                .foregroundStyle(.secondary)
        } else {
            ForEach(sets) { set in
                HStack(spacing: 12) {
                    Text("#\(set.orderIndex + 1)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 26, alignment: .leading)

                    HStack(spacing: 2) {
                        TextField("Wt", value: bindingWeight(for: set), format: .number)
                            .keyboardType(.decimalPad)
                            .frame(width: 60)
                            .focused($focusedField, equals: .weight(inst.persistentModelID, set.persistentModelID))
                        Text(settings.weightUnit.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(width: 30, alignment: .leading)
                    }

                    TextField("Reps", value: bindingInt(for: set, keyPath: \.reps), format: .number)
                        .keyboardType(.numberPad)
                        .frame(width: 70)
                        .focused($focusedField, equals: .reps(inst.persistentModelID, set.persistentModelID))

                    if settings.showRPEField {
                        TextField("RPE", value: bindingRPE(for: set), format: .number)
                            .keyboardType(.decimalPad)
                            .frame(width: 70)
                            .focused($focusedField, equals: .rpe(inst.persistentModelID, set.persistentModelID))
                    }

                    Spacer()
                }
            }
            .onDelete { offsets in
                deleteSets(inst: inst, offsets: offsets)
            }
        }
    }
    
    // MARK: - Field Navigation
    
    private func moveToNextField() {
        guard let current = focusedField else { return }
        
        let allInstances = orderedInstances
        var currentInstIndex: Int?
        var currentSetIndex: Int?
        var currentFieldIndex: Int = 0 // 0=weight, 1=reps, 2=rpe
        
        // Find current position
        for (instIdx, inst) in allInstances.enumerated() {
            let sets = (inst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
            for (setIdx, set) in sets.enumerated() {
                switch current {
                case .weight(let instId, let setId):
                    if inst.persistentModelID == instId && set.persistentModelID == setId {
                        currentInstIndex = instIdx
                        currentSetIndex = setIdx
                        currentFieldIndex = 0
                    }
                case .reps(let instId, let setId):
                    if inst.persistentModelID == instId && set.persistentModelID == setId {
                        currentInstIndex = instIdx
                        currentSetIndex = setIdx
                        currentFieldIndex = 1
                    }
                case .rpe(let instId, let setId):
                    if inst.persistentModelID == instId && set.persistentModelID == setId {
                        currentInstIndex = instIdx
                        currentSetIndex = setIdx
                        currentFieldIndex = 2
                    }
                }
            }
        }
        
        guard let instIdx = currentInstIndex, let setIdx = currentSetIndex else { return }
        
        let currentInst = allInstances[instIdx]
        let sets = (currentInst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
        let currentSet = sets[setIdx]
        
        // Determine next field
        let maxFieldIndex = settings.showRPEField ? 2 : 1 // 0=weight, 1=reps, 2=rpe
        
        if currentFieldIndex < maxFieldIndex {
            // Move to next field in same set
            switch currentFieldIndex {
            case 0: // weight -> reps
                focusedField = .reps(currentInst.persistentModelID, currentSet.persistentModelID)
            case 1: // reps -> rpe (if enabled)
                if settings.showRPEField {
                    focusedField = .rpe(currentInst.persistentModelID, currentSet.persistentModelID)
                } else {
                    moveToNextSet(instIdx: instIdx, setIdx: setIdx)
                }
            default:
                break
            }
        } else {
            // Move to next set (or create new one)
            moveToNextSet(instIdx: instIdx, setIdx: setIdx)
        }
    }
    
    private func moveToNextSet(instIdx: Int, setIdx: Int) {
        let allInstances = orderedInstances
        let currentInst = allInstances[instIdx]
        let sets = (currentInst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
        
        if setIdx < sets.count - 1 {
            // Move to next set in same exercise
            let nextSet = sets[setIdx + 1]
            focusedField = .weight(currentInst.persistentModelID, nextSet.persistentModelID)
        } else {
            // Last set - check if there's a next exercise
            if instIdx < allInstances.count - 1 {
                // Move to first set of next exercise
                let nextInst = allInstances[instIdx + 1]
                let nextSets = (nextInst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
                if let firstSet = nextSets.first {
                    focusedField = .weight(nextInst.persistentModelID, firstSet.persistentModelID)
                } else {
                    // No sets in next exercise, add one
                    addSet(to: nextInst)
                    let newSets = (nextInst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
                    if let newSet = newSets.first {
                        focusedField = .weight(nextInst.persistentModelID, newSet.persistentModelID)
                    }
                }
            } else {
                // Last set of last exercise - add new set to current exercise
                addSet(to: currentInst)
                let newSets = (currentInst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
                if let newSet = newSets.last {
                    focusedField = .weight(currentInst.persistentModelID, newSet.persistentModelID)
                }
            }
        }
    }
    
    private func moveToPreviousField() {
        guard let current = focusedField else { return }
        
        let allInstances = orderedInstances
        var currentInstIndex: Int?
        var currentSetIndex: Int?
        var currentFieldIndex: Int = 0
        
        // Find current position
        for (instIdx, inst) in allInstances.enumerated() {
            let sets = (inst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
            for (setIdx, set) in sets.enumerated() {
                switch current {
                case .weight(let instId, let setId):
                    if inst.persistentModelID == instId && set.persistentModelID == setId {
                        currentInstIndex = instIdx
                        currentSetIndex = setIdx
                        currentFieldIndex = 0
                    }
                case .reps(let instId, let setId):
                    if inst.persistentModelID == instId && set.persistentModelID == setId {
                        currentInstIndex = instIdx
                        currentSetIndex = setIdx
                        currentFieldIndex = 1
                    }
                case .rpe(let instId, let setId):
                    if inst.persistentModelID == instId && set.persistentModelID == setId {
                        currentInstIndex = instIdx
                        currentSetIndex = setIdx
                        currentFieldIndex = 2
                    }
                }
            }
        }
        
        guard let instIdx = currentInstIndex, let setIdx = currentSetIndex else { return }
        
        let currentInst = allInstances[instIdx]
        let sets = (currentInst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
        let currentSet = sets[setIdx]
        
        if currentFieldIndex > 0 {
            // Move to previous field in same set
            switch currentFieldIndex {
            case 1: // reps -> weight
                focusedField = .weight(currentInst.persistentModelID, currentSet.persistentModelID)
            case 2: // rpe -> reps
                focusedField = .reps(currentInst.persistentModelID, currentSet.persistentModelID)
            default:
                break
            }
        } else {
            // Move to previous set
            if setIdx > 0 {
                // Previous set in same exercise
                let prevSet = sets[setIdx - 1]
                let maxField = settings.showRPEField ? 2 : 1
                switch maxField {
                case 2:
                    focusedField = .rpe(currentInst.persistentModelID, prevSet.persistentModelID)
                case 1:
                    focusedField = .reps(currentInst.persistentModelID, prevSet.persistentModelID)
                default:
                    focusedField = .weight(currentInst.persistentModelID, prevSet.persistentModelID)
                }
            } else if instIdx > 0 {
                // First set - move to last set of previous exercise
                let prevInst = allInstances[instIdx - 1]
                let prevSets = (prevInst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
                if let lastSet = prevSets.last {
                    let maxField = settings.showRPEField ? 2 : 1
                    switch maxField {
                    case 2:
                        focusedField = .rpe(prevInst.persistentModelID, lastSet.persistentModelID)
                    case 1:
                        focusedField = .reps(prevInst.persistentModelID, lastSet.persistentModelID)
                    default:
                        focusedField = .weight(prevInst.persistentModelID, lastSet.persistentModelID)
                    }
                }
            }
        }
    }

    // MARK: - Data helpers

    private func ensureInstancesArray() {
        if session.exerciseInstances == nil { session.exerciseInstances = [] }
    }

    private func ensureSetsArray(for inst: ExerciseInstance) {
        if inst.sets == nil { inst.sets = [] }
    }

    private func addExercises(_ exercises: [Exercise]) {
        ensureInstancesArray()

        let currentMax = (session.exerciseInstances ?? []).map(\.orderIndex).max() ?? -1
        var nextIndex = currentMax + 1

        let existingExerciseIDs = Set((session.exerciseInstances ?? []).compactMap { $0.exercise?.persistentModelID })

        for ex in exercises {
            if existingExerciseIDs.contains(ex.persistentModelID) { continue }

            let inst = ExerciseInstance(session: session, exercise: ex, orderIndex: nextIndex)
            session.exerciseInstances?.append(inst)
            modelContext.insert(inst)

            // Create an initial empty set row (optional; remove if you don’t want this)
            addSet(to: inst)

            nextIndex += 1
        }
    }

    private func addSet(to inst: ExerciseInstance) {
        ensureSetsArray(for: inst)

        let currentMax = (inst.sets ?? []).map(\.orderIndex).max() ?? -1
        let next = currentMax + 1

        let set = SetEntry(exerciseInstance: inst, orderIndex: next)
        inst.sets?.append(set)
        modelContext.insert(set)
    }

    private func deleteInstances(at offsets: IndexSet) {
        ensureInstancesArray()

        let items = orderedInstances
        for idx in offsets {
            let inst = items[idx]
            session.exerciseInstances?.removeAll { $0.persistentModelID == inst.persistentModelID }
            modelContext.delete(inst) // cascades sets due to deleteRule
        }
        renumberExerciseOrder()
    }

    private func moveInstances(from source: IndexSet, to destination: Int) {
        ensureInstancesArray()

        var items = orderedInstances
        items.move(fromOffsets: source, toOffset: destination)

        for (i, inst) in items.enumerated() {
            inst.orderIndex = i
        }
    }

    private func renumberExerciseOrder() {
        let items = orderedInstances
        for (i, inst) in items.enumerated() {
            inst.orderIndex = i
        }
    }

    private func deleteSets(inst: ExerciseInstance, offsets: IndexSet) {
        ensureSetsArray(for: inst)

        let sets = (inst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
        for idx in offsets {
            let s = sets[idx]
            inst.sets?.removeAll { $0.persistentModelID == s.persistentModelID }
            modelContext.delete(s)
        }
        renumberSetOrder(inst: inst)
    }

    private func renumberSetOrder(inst: ExerciseInstance) {
        let sets = (inst.sets ?? []).sorted { $0.orderIndex < $1.orderIndex }
        for (i, s) in sets.enumerated() {
            s.orderIndex = i
        }
    }

    // MARK: - Bindings for optional numeric fields

    private func bindingDouble(for set: SetEntry, keyPath: ReferenceWritableKeyPath<SetEntry, Double?>) -> Binding<Double?> {
        Binding(
            get: { set[keyPath: keyPath] },
            set: { set[keyPath: keyPath] = $0 }
        )
    }

    private func bindingInt(for set: SetEntry, keyPath: ReferenceWritableKeyPath<SetEntry, Int?>) -> Binding<Int?> {
        Binding(
            get: { set[keyPath: keyPath] },
            set: { set[keyPath: keyPath] = $0 }
        )
    }
    
    private func bindingRPE(for set: SetEntry) -> Binding<Double?> {
        Binding(
            get: { 
                guard let rpe = set.rpe else { return nil }
                // Clamp to valid range
                if rpe < 1.0 {
                    return 1.0
                } else if rpe > 10.0 {
                    return 10.0
                }
                return rpe
            },
            set: { 
                if let value = $0 {
                    // Clamp to valid range
                    let clamped = min(max(value, 1.0), 10.0)
                    set.rpe = clamped
                } else {
                    set.rpe = nil
                }
            }
        )
    }
    
    private func bindingWeight(for set: SetEntry) -> Binding<Double?> {
        Binding(
            get: {
                guard let weight = set.weight else { return nil }
                return settings.weightForDisplay(weight)
            },
            set: { newValue in
                if let value = newValue {
                    set.weight = settings.weightForStorage(value)
                } else {
                    set.weight = nil
                }
            }
        )
    }
}

// MARK: - Picker Views
// Moved to PickerViews.swift for better UIKit integration
