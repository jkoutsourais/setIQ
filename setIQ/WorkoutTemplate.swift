import Foundation
import SwiftData

@Model
final class WorkoutTemplate {
    var name: String = ""
    var createdAt: Date = Date()
    
    @Relationship(deleteRule: .cascade, inverse: \TemplateExerciseInstance.template)
    var exerciseInstances: [TemplateExerciseInstance]?
    
    init(name: String, createdAt: Date = Date()) {
        self.name = name
        self.createdAt = createdAt
        self.exerciseInstances = []
    }
}

@Model
final class TemplateExerciseInstance {
    var template: WorkoutTemplate?
    var exercise: Exercise?
    
    var orderIndex: Int = 0
    var notes: String?
    
    @Relationship(deleteRule: .cascade, inverse: \TemplateSetEntry.exerciseInstance)
    var sets: [TemplateSetEntry]?
    
    init(template: WorkoutTemplate, exercise: Exercise, orderIndex: Int, notes: String? = nil) {
        self.template = template
        self.exercise = exercise
        self.orderIndex = orderIndex
        self.notes = notes
        self.sets = []
    }
}

@Model
final class TemplateSetEntry {
    var orderIndex: Int = 0
    
    // Store default/target values (optional)
    var targetWeight: Double?
    var targetReps: Int?
    var targetRPE: Double?
    
    // Relationship back to TemplateExerciseInstance
    var exerciseInstance: TemplateExerciseInstance?
    
    init(exerciseInstance: TemplateExerciseInstance, orderIndex: Int, targetWeight: Double? = nil, targetReps: Int? = nil, targetRPE: Double? = nil) {
        self.exerciseInstance = exerciseInstance
        self.orderIndex = orderIndex
        self.targetWeight = targetWeight
        self.targetReps = targetReps
        self.targetRPE = targetRPE
    }
}

