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
    guard let url = Bundle.main.url(forResource: "ExerciseCatalog", withExtension: "json") else {
        assertionFailure("ExerciseCatalog.json not found in app bundle.")
        return
    }

    do {
        let data = try Data(contentsOf: url)
        let rows = try JSONDecoder().decode([ExerciseSeedRow].self, from: data)
        
        // Always check CloudKit/local database for existing exercises
        // This handles CloudKit sync - if exercises exist in CloudKit, they'll be fetched
        var allExercisesDescriptor = FetchDescriptor<Exercise>()
        // Don't limit - we need to check ALL exercises (including from CloudKit)
        let allExisting = (try? modelContext.fetch(allExercisesDescriptor)) ?? []
        let existingNames = Set(allExisting.map { $0.name.lowercased() })

        // Only seed if we don't have any exercises from the catalog
        // If CloudKit has synced exercises, we won't add duplicates
        let catalogNames = Set(rows.map { $0.name.lowercased() })
        let hasCatalogExercises = !catalogNames.isDisjoint(with: existingNames)
        
        // If we already have exercises from the catalog, don't seed
        if hasCatalogExercises && !allExisting.isEmpty {
            return
        }

        var addedCount = 0
        for r in rows {
            // Skip if exercise with same name already exists (from CloudKit or local)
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
            addedCount += 1
        }
        
        // Save to ensure CloudKit sync happens
        if addedCount > 0 {
            try? modelContext.save()
        }
    } catch {
        assertionFailure("Failed to seed exercises: \(error)")
    }
}

// Cleanup function to remove duplicate exercises
@MainActor
func cleanupDuplicateExercises(modelContext: ModelContext) {
    var allExercisesDescriptor = FetchDescriptor<Exercise>()
    let allExercises = (try? modelContext.fetch(allExercisesDescriptor)) ?? []
    
    // Group by name (case-insensitive)
    var seenNames: [String: Exercise] = [:]
    var duplicatesToDelete: [Exercise] = []
    
    for exercise in allExercises {
        let nameKey = exercise.name.lowercased()
        if let existing = seenNames[nameKey] {
            // Keep the one with more instances (more likely to be in use)
            // If tied, keep the first one
            let existingInstances = (existing.instances ?? []).count + (existing.templateInstances ?? []).count
            let currentInstances = (exercise.instances ?? []).count + (exercise.templateInstances ?? []).count
            
            if currentInstances > existingInstances {
                // Current exercise is more used, delete the existing one
                duplicatesToDelete.append(existing)
                seenNames[nameKey] = exercise
            } else {
                // Keep existing, delete current
                duplicatesToDelete.append(exercise)
            }
        } else {
            seenNames[nameKey] = exercise
        }
    }
    
    // Delete duplicates
    for duplicate in duplicatesToDelete {
        modelContext.delete(duplicate)
    }
    
    // Save changes (will sync to CloudKit)
    try? modelContext.save()
}
