import Foundation
import SwiftData

struct ExerciseSeedRow: Decodable {
    let name: String
    let movement: String
    let equipment: String
    let primary: [String]
    let secondary: [String]?
}

@MainActor
func seedExercisesFromBundleIfNeeded(modelContext: ModelContext) {
    var descriptor = FetchDescriptor<Exercise>()
    descriptor.fetchLimit = 1

    let existing = (try? modelContext.fetch(descriptor)) ?? []
    guard existing.isEmpty else { return }


    guard let url = Bundle.main.url(forResource: "ExerciseCatalog", withExtension: "json") else {
        assertionFailure("ExerciseCatalog.json not found in app bundle.")
        return
    }

    do {
        let data = try Data(contentsOf: url)
        let rows = try JSONDecoder().decode([ExerciseSeedRow].self, from: data)
        
        // Get all existing exercise names to avoid duplicates
        var allExercisesDescriptor = FetchDescriptor<Exercise>()
        let allExisting = (try? modelContext.fetch(allExercisesDescriptor)) ?? []
        let existingNames = Set(allExisting.map { $0.name.lowercased() })

        for r in rows {
            // Skip if exercise with same name already exists
            if existingNames.contains(r.name.lowercased()) {
                continue
            }
            
            let ex = Exercise(
                name: r.name,
                movements: [r.movement], // Convert single movement to array
                equipment: r.equipment,
                primary: r.primary,
                secondary: r.secondary ?? []
            )
            modelContext.insert(ex)
        }
    } catch {
        assertionFailure("Failed to seed exercises: \(error)")
    }
}
