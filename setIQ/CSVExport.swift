import Foundation
import SwiftData

/// Generates a CSV file from all workout sessions
@MainActor
func generateWorkoutLogCSV(modelContext: ModelContext, settings: AppSettings) throws -> URL {
    // Fetch all sessions, sorted by date
    let descriptor = FetchDescriptor<Session>(
        sortBy: [SortDescriptor(\.date, order: .forward)]
    )
    let sessions = (try? modelContext.fetch(descriptor)) ?? []
    
    // CSV header
    var csvRows: [String] = [
        "date,session_title,exercise,exercise_order,set_number,weight,reps,rpe,session_notes,exercise_notes"
    ]
    
    // Date formatter for CSV
    let dateFormatter = DateFormatter()
    dateFormatter.dateFormat = "yyyy-MM-dd"
    
    // Process each session
    for session in sessions {
        let sessionDate = dateFormatter.string(from: session.date)
        let sessionTitle = escapeCSVField(session.title)
        let sessionNotes = escapeCSVField(session.notes ?? "")
        
        // Get ordered exercise instances
        let exerciseInstances = (session.exerciseInstances ?? [])
            .sorted { $0.orderIndex < $1.orderIndex }
        
        for exerciseInstance in exerciseInstances {
            let exerciseName = escapeCSVField(exerciseInstance.exercise?.name ?? "Unknown Exercise")
            let exerciseOrder = exerciseInstance.orderIndex
            let exerciseNotes = escapeCSVField(exerciseInstance.notes ?? "")
            
            // Get ordered sets
            let sets = (exerciseInstance.sets ?? [])
                .sorted { $0.orderIndex < $1.orderIndex }
            
            for set in sets {
                let setNumber = set.orderIndex + 1 // 1-indexed for display
                
                // Format weight (convert to display units)
                let weightString: String
                if let weight = set.weight {
                    let displayWeight = settings.weightForDisplay(weight)
                    weightString = String(format: "%.2f", displayWeight)
                } else {
                    weightString = ""
                }
                
                // Format reps
                let repsString = set.reps.map { String($0) } ?? ""
                
                // Format RPE
                let rpeString: String
                if let rpe = set.rpe {
                    rpeString = String(format: "%.1f", rpe)
                } else {
                    rpeString = ""
                }
                
                // Build CSV row
                let row = [
                    sessionDate,
                    sessionTitle,
                    exerciseName,
                    String(exerciseOrder),
                    String(setNumber),
                    weightString,
                    repsString,
                    rpeString,
                    sessionNotes,
                    exerciseNotes
                ].joined(separator: ",")
                
                csvRows.append(row)
            }
        }
    }
    
    // Create CSV content
    let csvContent = csvRows.joined(separator: "\n")
    
    // Write to temporary file
    let tempDir = FileManager.default.temporaryDirectory
    let fileName = "workout_log_\(dateFormatter.string(from: Date())).csv"
    let fileURL = tempDir.appendingPathComponent(fileName)
    
    try csvContent.write(to: fileURL, atomically: true, encoding: .utf8)
    
    return fileURL
}

/// Escapes a CSV field value (handles quotes and commas)
private func escapeCSVField(_ value: String) -> String {
    // If the value contains comma, quote, or newline, wrap in quotes and escape quotes
    if value.contains(",") || value.contains("\"") || value.contains("\n") {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
    return value
}

