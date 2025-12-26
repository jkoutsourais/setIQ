import SwiftUI
import SwiftData

@main
struct setIQApp: App {

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([Session.self, Exercise.self, ExerciseInstance.self, SetEntry.self, WorkoutTemplate.self, TemplateExerciseInstance.self, TemplateSetEntry.self])


        // Local-only configuration (always works)
        let localConfig = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        // Try CloudKit configuration; if it fails (no iCloud, simulator, etc.), fall back to local.
        let cloudContainerID = "iCloud.setIQ" // must match your Signing & Capabilities container ID

        let cloudConfig = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .private(cloudContainerID)
        )

        do {
            // Prefer CloudKit when it’s usable
            return try ModelContainer(for: schema, configurations: [cloudConfig])
        } catch {
            // Fall back gracefully (no iCloud account, etc.)
            return (try? ModelContainer(for: schema, configurations: [localConfig]))
            ?? { fatalError("Failed to create ANY ModelContainer: \(error)") }()
        }
    }()

    var body: some Scene {
        WindowGroup {
            OverviewView()
        }
        .modelContainer(sharedModelContainer)
    }
}
