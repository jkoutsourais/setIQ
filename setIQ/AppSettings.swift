import Foundation
import SwiftUI
import Combine

enum WeightUnit: String, CaseIterable, Hashable {
    case kilograms = "kg"
    case pounds = "lbs"
    
    var displayName: String {
        rawValue.uppercased()
    }
}

class AppSettings: ObservableObject {
    var objectWillChange = PassthroughSubject<Void, Never>()

    static let shared = AppSettings()
    
    private init() {}
    
    @AppStorage("weightUnit") private var weightUnitRaw: String = WeightUnit.pounds.rawValue
    @AppStorage("firstDayOfWeek") private var firstDayOfWeekRaw: Int = 1 // 1 = Sunday
    @AppStorage("showRPE") private var showRPE: Bool = true
    @AppStorage("defaultRPE") private var defaultRPE: Double = 8.0
    
    var weightUnit: WeightUnit {
        get {
            WeightUnit(rawValue: weightUnitRaw) ?? .pounds
        }
        set {
            objectWillChange.send()
            weightUnitRaw = newValue.rawValue
        }
    }
    
    var firstDayOfWeek: Int {
        get { firstDayOfWeekRaw }
        set {
            objectWillChange.send()
            firstDayOfWeekRaw = newValue
        }
    }
    
    var showRPEField: Bool {
        get { showRPE }
        set {
            objectWillChange.send()
            showRPE = newValue
        }
    }
    
    var defaultRPEValue: Double {
        get { defaultRPE }
        set {
            objectWillChange.send()
            defaultRPE = newValue
        }
    }
    
    // Convert weight for display
    func formatWeight(_ weight: Double?) -> String {
        guard let weight = weight else { return "" }
        
        switch weightUnit {
        case .kilograms:
            // If stored in lbs, convert to kg (assuming data is stored in lbs)
            let kg = weight * 0.453592
            return String(format: "%.1f", kg)
        case .pounds:
            return String(format: "%.1f", weight)
        }
    }
    
    // Convert weight for storage (always store in lbs internally)
    func weightForStorage(_ displayWeight: Double) -> Double {
        switch weightUnit {
        case .kilograms:
            // Convert kg to lbs for storage
            return displayWeight / 0.453592
        case .pounds:
            return displayWeight
        }
    }
    
    // Get weight from storage for display
    func weightForDisplay(_ storedWeight: Double) -> Double {
        switch weightUnit {
        case .kilograms:
            return storedWeight * 0.453592
        case .pounds:
            return storedWeight
        }
    }
}

