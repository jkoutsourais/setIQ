import SwiftUI
import SwiftData

struct OverviewView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedDate: Date = Date()
    @State private var visibleMonthDate: Date = Date()
    @State private var showingStartSession: Bool = false
    @State private var showingSettings: Bool = false
    @State private var didSeedExercises: Bool = false

    @Query(sort: \Session.date, order: .reverse) private var allSessions: [Session]

    private var sessionsForSelectedDay: [Session] {
        let cal = Calendar.current
        return allSessions.filter { cal.isDate($0.date, inSameDayAs: selectedDate) }
    }
    
    private var markedDates: Set<Date> {
        let cal = Calendar.current
        let days = allSessions.map { cal.startOfDay(for: $0.date) }
        return Set(days)
    }


    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {

                VStack(spacing: 8) {
                    // Month header
                    HStack {
                        Text(visibleMonthDate.formatted(.dateTime.month(.wide).year()))
                            .font(.title2)
                            .fontWeight(.semibold)
                        Spacer()
                    }
                    .padding(.horizontal, 4)
                    
                    // Weekday headers
                    HStack(spacing: 0) {
                        ForEach(Array(["S", "M", "T", "W", "T", "F", "S"].enumerated()), id: \.offset) { index, day in
                            Text(day)
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 4)
                    
                    CalendarView(selectedDate: $selectedDate, visibleMonth: $visibleMonthDate, markedDates: markedDates)
                        .frame(height: 320)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 4)
                .background(.thinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16))


                // Day header + primary CTA
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selectedDate.formatted(date: .long, time: .omitted))
                            .font(.headline)
                        Text("\(sessionsForSelectedDay.count) session(s)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Add Workout") {
                        showingStartSession = true
                    }
                    .buttonStyle(.borderedProminent)
                }

                // Sessions list for the selected day
                Group {
                    if sessionsForSelectedDay.isEmpty {
                        ContentUnavailableView("No workout logged",
                                               systemImage: "calendar.badge.plus",
                                               description: Text("Tap Add Workout to start a session for this day."))
                            .padding(.top, 8)
                    } else {
                        List {
                            ForEach(sessionsForSelectedDay) { session in
                                NavigationLink {
                                    SessionDetailView(session: session)
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(session.title)
                                        if let start = session.startTime {
                                            Text(start.formatted(date: .omitted, time: .shortened))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                            .onDelete { indexSet in
                                for idx in indexSet {
                                    modelContext.delete(sessionsForSelectedDay[idx])
                                }
                            }
                        }

                        .listStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity)

                Spacer(minLength: 0)
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: {
                        showingSettings = true
                    }) {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 18, weight: .medium))
                    }
                }
            }
            .sheet(isPresented: $showingStartSession) {
                StartSessionView(date: selectedDate)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .task {
                // Seed exercise catalog once (safe to call repeatedly; seeder should be idempotent)
                if !didSeedExercises {
                    didSeedExercises = true
                    seedExercisesFromBundleIfNeeded(modelContext: modelContext)
                }
            }
        }
    }
}
