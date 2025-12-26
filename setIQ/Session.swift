import Foundation
import SwiftData

@Model
final class Session {
    var date: Date = Date()
    var title: String = "Workout"
    var startTime: Date?
    var endTime: Date?
    var notes: String?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseInstance.session)
    var exerciseInstances: [ExerciseInstance]?

    init(date: Date = Date(),
         title: String = "Workout",
         startTime: Date? = nil,
         endTime: Date? = nil,
         notes: String? = nil) {
        self.date = date
        self.title = title
        self.startTime = startTime
        self.endTime = endTime
        self.notes = notes
        self.exerciseInstances = []
    }
}
