import Foundation
import SwiftData

@Model
final class ExerciseInstance {
    var session: Session?
    var exercise: Exercise?

    var orderIndex: Int = 0
    var notes: String?

    @Relationship(deleteRule: .cascade, inverse: \SetEntry.exerciseInstance)
    var sets: [SetEntry]?

    init(session: Session, exercise: Exercise, orderIndex: Int, notes: String? = nil) {
        self.session = session
        self.exercise = exercise
        self.orderIndex = orderIndex
        self.notes = notes
        self.sets = []
    }
}
