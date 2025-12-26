import Foundation
import SwiftData

@Model
final class Exercise {
    var name: String = ""
    var movements: [String] = []  // "squat", "hinge", "push", "pull", "carry", "core" (can be multiple)
    var equipment: String = ""    // "barbell", "dumbbell", "machine", "cable", "bodyweight", "kettlebell", "other"

    var primary: [String] = []
    var secondary: [String] = []

    // Inverse needed for CloudKit (because ExerciseInstance.exercise points to Exercise)
    @Relationship(inverse: \ExerciseInstance.exercise)
    var instances: [ExerciseInstance]?
    
    // Inverse for TemplateExerciseInstance
    @Relationship(inverse: \TemplateExerciseInstance.exercise)
    var templateInstances: [TemplateExerciseInstance]?

    init(name: String, movements: [String], equipment: String, primary: [String], secondary: [String] = []) {
        self.name = name
        self.movements = movements
        self.equipment = equipment
        self.primary = primary
        self.secondary = secondary
        self.instances = []
        self.templateInstances = []
    }
}
