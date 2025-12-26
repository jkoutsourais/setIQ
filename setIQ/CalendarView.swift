import SwiftUI
import JTAppleCalendar

struct CalendarView: UIViewRepresentable {
    @Binding var selectedDate: Date
    @Binding var visibleMonth: Date
    var markedDates: Set<Date> = []
    
    func makeUIView(context: Context) -> JTACMonthView {
        let calendar = JTACMonthView()
        calendar.calendarDelegate = context.coordinator
        calendar.calendarDataSource = context.coordinator
        calendar.scrollingMode = .stopAtEachCalendarFrame
        calendar.scrollDirection = .horizontal
        calendar.showsHorizontalScrollIndicator = false
        calendar.backgroundColor = .clear
        
        // Register custom cell
        calendar.register(DateCell.self, forCellWithReuseIdentifier: "DateCell")
        
        // Configure appearance
        calendar.minimumLineSpacing = 0
        calendar.minimumInteritemSpacing = 0
        
        // Set initial visible date
        calendar.scrollToDate(selectedDate, animateScroll: false)
        
        return calendar
    }
    
    func updateUIView(_ uiView: JTACMonthView, context: Context) {
        // Update marked dates
        context.coordinator.updateMarkedDates(markedDates)
        
        // Only update selected date if it actually changed
        let cal = Calendar.current
        let newSelectedDate = selectedDate
        if !cal.isDate(context.coordinator.lastSelectedDate, inSameDayAs: newSelectedDate) {
            context.coordinator.lastSelectedDate = newSelectedDate
            // Update binding only when it actually changes
            if !cal.isDate(context.coordinator.selectedDate, inSameDayAs: newSelectedDate) {
                context.coordinator.selectedDate = newSelectedDate
            }
            
            // Only scroll to selected date if:
            // 1. User isn't currently scrolling
            // 2. The selected date's month is different from visible month
            if !context.coordinator.isUserScrolling {
                let selectedMonth = cal.dateInterval(of: .month, for: newSelectedDate)?.start ?? newSelectedDate
                let visibleMonth = cal.dateInterval(of: .month, for: context.coordinator.lastVisibleMonth)?.start ?? context.coordinator.lastVisibleMonth
                
                if !cal.isDate(selectedMonth, inSameDayAs: visibleMonth) {
                    // Scroll to the selected date's month
                    uiView.scrollToDate(newSelectedDate, animateScroll: true)
                    // Update last visible month to prevent re-scrolling
                    context.coordinator.lastVisibleMonth = newSelectedDate
                }
            }
        }
        
        // Reload data to update decorations
        uiView.reloadData()
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(selectedDate: $selectedDate, visibleMonth: $visibleMonth, markedDates: markedDates)
    }
    
    final class Coordinator: NSObject, JTACMonthViewDelegate, JTACMonthViewDataSource {
        @Binding var selectedDate: Date
        @Binding var visibleMonth: Date
        var markedDates: Set<Date> = []
        var lastSelectedDate: Date = Date()
        var isUserScrolling: Bool = false
        var lastVisibleMonth: Date = Date()
        
        init(selectedDate: Binding<Date>, visibleMonth: Binding<Date>, markedDates: Set<Date>) {
            _selectedDate = selectedDate
            _visibleMonth = visibleMonth
            self.markedDates = markedDates
            self.lastSelectedDate = selectedDate.wrappedValue
            self.lastVisibleMonth = selectedDate.wrappedValue
        }
        
        func updateMarkedDates(_ dates: Set<Date>) {
            markedDates = dates
        }
        
        // MARK: - JTACMonthViewDataSource
        
        func configureCalendar(_ calendar: JTACMonthView) -> ConfigurationParameters {
            let startDate = Calendar.current.date(byAdding: .year, value: -1, to: Date())!
            let endDate = Calendar.current.date(byAdding: .year, value: 1, to: Date())!
            
            return ConfigurationParameters(
                startDate: startDate,
                endDate: endDate,
                numberOfRows: 6,
                calendar: Calendar.current,
                generateInDates: .forAllMonths,
                generateOutDates: .tillEndOfGrid,
                firstDayOfWeek: .sunday,
                hasStrictBoundaries: true
            )
        }
        
        // MARK: - JTACMonthViewDelegate
        
        func calendar(_ calendar: JTACMonthView, cellForItemAt date: Date, cellState: CellState, indexPath: IndexPath) -> JTACDayCell {
            let cell = calendar.dequeueReusableJTAppleCell(withReuseIdentifier: "DateCell", for: indexPath) as! DateCell
            configureCell(cell: cell, cellState: cellState, date: date)
            return cell
        }
        
        func calendar(_ calendar: JTACMonthView, willDisplay cell: JTACDayCell, forItemAt date: Date, cellState: CellState, indexPath: IndexPath) {
            configureCell(cell: cell as! DateCell, cellState: cellState, date: date)
        }
        
        func calendar(_ calendar: JTACMonthView, didSelectDate date: Date, cell: JTACDayCell?, cellState: CellState, indexPath: IndexPath) {
            selectedDate = date
        }
        
        func calendar(_ calendar: JTACMonthView, shouldSelectDate date: Date, cell: JTACDayCell?, cellState: CellState, indexPath: IndexPath) -> Bool {
            return true
        }
        
        func calendar(_ calendar: JTACMonthView, didScrollToDateSegmentWith visibleDates: DateSegmentInfo) {
            // This is called when user scrolls - mark that user is scrolling
            isUserScrolling = true
            
            // Update visible month when calendar scrolls
            if let monthDate = visibleDates.monthDates.first?.date {
                let cal = Calendar.current
                let monthStart = cal.dateInterval(of: .month, for: monthDate)?.start ?? monthDate
                
                // Only update if month actually changed
                let lastMonthStart = cal.dateInterval(of: .month, for: lastVisibleMonth)?.start ?? lastVisibleMonth
                if !cal.isDate(monthStart, inSameDayAs: lastMonthStart) {
                    lastVisibleMonth = monthDate
                    visibleMonth = monthDate
                }
            }
            
            // Reset scrolling flag after a delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.isUserScrolling = false
            }
        }
        
        private func configureCell(cell: DateCell, cellState: CellState, date: Date) {
            cell.dateLabel.text = cellState.text
            
            // Configure cell appearance
            if cellState.dateBelongsTo == .thisMonth {
                cell.dateLabel.textColor = .label
            } else {
                cell.dateLabel.textColor = .secondaryLabel
            }
            
            // Mark selected date
            let cal = Calendar.current
            if cal.isDate(date, inSameDayAs: selectedDate) {
                cell.selectedView.isHidden = false
                cell.dateLabel.textColor = .white
            } else {
                cell.selectedView.isHidden = true
            }
            
            // Show dot for marked dates
            let isMarked = markedDates.contains { cal.isDate($0, inSameDayAs: date) }
            cell.dotView.isHidden = !isMarked
        }
    }
}

// Custom cell for calendar dates
class DateCell: JTACDayCell {
    let dateLabel = UILabel()
    let selectedView = UIView()
    let dotView = UIView()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }
    
    private func setupViews() {
        // Selected background
        selectedView.backgroundColor = .systemBlue
        selectedView.layer.cornerRadius = 16
        selectedView.isHidden = true
        contentView.addSubview(selectedView)
        selectedView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            selectedView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            selectedView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            selectedView.widthAnchor.constraint(equalToConstant: 32),
            selectedView.heightAnchor.constraint(equalToConstant: 32)
        ])
        
        // Date label
        dateLabel.textAlignment = .center
        dateLabel.font = .systemFont(ofSize: 16, weight: .medium)
        contentView.addSubview(dateLabel)
        dateLabel.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            dateLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            dateLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor)
        ])
        
        // Dot indicator
        dotView.backgroundColor = .systemBlue
        dotView.layer.cornerRadius = 3
        dotView.isHidden = true
        contentView.addSubview(dotView)
        dotView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            dotView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            dotView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),
            dotView.widthAnchor.constraint(equalToConstant: 6),
            dotView.heightAnchor.constraint(equalToConstant: 6)
        ])
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        dateLabel.text = nil
        selectedView.isHidden = true
        dotView.isHidden = true
    }
}
