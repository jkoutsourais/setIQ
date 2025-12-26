import Foundation
import SwiftData

@Model
final class SetEntry {
    var orderIndex: Int = 0

    // Make them optional for easy entry; you can validate later.
    var weight: Double?
    var reps: Int?
    var rpe: Double?

    // Relationship back to ExerciseInstance (inverse set on parent side)
    var exerciseInstance: ExerciseInstance?

    init(exerciseInstance: ExerciseInstance, orderIndex: Int) {
        self.exerciseInstance = exerciseInstance
        self.orderIndex = orderIndex
    }
}
