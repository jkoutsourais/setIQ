import SwiftUI
import UIKit

// MARK: - Reps Picker

struct RepsPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedReps: Int?
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                RepsPickerUIKit(selectedReps: $selectedReps)
                    .frame(height: 216)
            }
            .navigationTitle("Select Reps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct RepsPickerUIKit: UIViewRepresentable {
    @Binding var selectedReps: Int?
    
    func makeUIView(context: Context) -> UIPickerView {
        let picker = UIPickerView()
        picker.delegate = context.coordinator
        picker.dataSource = context.coordinator
        // Ensure picker is interactive
        picker.isUserInteractionEnabled = true
        return picker
    }
    
    func updateUIView(_ uiView: UIPickerView, context: Context) {
        // Only update on initial load, not during user interaction
        guard !context.coordinator.isUserInteracting else { return }
        
        if let reps = selectedReps, reps >= 1 && reps <= 100 {
            let targetRow = reps
            if uiView.selectedRow(inComponent: 0) != targetRow {
                uiView.selectRow(targetRow, inComponent: 0, animated: false)
            }
        } else {
            if uiView.selectedRow(inComponent: 0) != 0 {
                uiView.selectRow(0, inComponent: 0, animated: false)
            }
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(selectedReps: $selectedReps)
    }
    
    class Coordinator: NSObject, UIPickerViewDelegate, UIPickerViewDataSource {
        @Binding var selectedReps: Int?
        var isUserInteracting: Bool = false
        
        init(selectedReps: Binding<Int?>) {
            _selectedReps = selectedReps
        }
        
        func numberOfComponents(in pickerView: UIPickerView) -> Int {
            return 1
        }
        
        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
            return 101 // 0-100 (0 is "—", 1-100 are reps)
        }
        
        func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
            if row == 0 {
                return "—"
            }
            return "\(row)"
        }
        
        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            isUserInteracting = true
            if row == 0 {
                selectedReps = nil
            } else {
                selectedReps = row
            }
            // Reset flag after a delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.isUserInteracting = false
            }
        }
    }
}

// MARK: - RPE Picker

struct RPEPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedRPE: Double?
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                RPEPickerUIKit(selectedRPE: $selectedRPE)
                    .frame(height: 216)
            }
            .navigationTitle("Select RPE")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct RPEPickerUIKit: UIViewRepresentable {
    @Binding var selectedRPE: Double?
    
    private let rpeValues: [Double?] = {
        var values: [Double?] = [nil] // First is "—"
        for rpe in stride(from: 1.0, through: 10.0, by: 0.5) {
            values.append(rpe)
        }
        return values
    }()
    
    func makeUIView(context: Context) -> UIPickerView {
        let picker = UIPickerView()
        picker.delegate = context.coordinator
        picker.dataSource = context.coordinator
        // Ensure picker is interactive
        picker.isUserInteractionEnabled = true
        return picker
    }
    
    func updateUIView(_ uiView: UIPickerView, context: Context) {
        // Only update on initial load, not during user interaction
        guard !context.coordinator.isUserInteracting else { return }
        
        if let rpe = selectedRPE, rpe >= 1.0 && rpe <= 10.0 {
            if let index = rpeValues.firstIndex(where: { abs(($0 ?? 0) - rpe) < 0.01 }) {
                if uiView.selectedRow(inComponent: 0) != index {
                    uiView.selectRow(index, inComponent: 0, animated: false)
                }
            }
        } else {
            if uiView.selectedRow(inComponent: 0) != 0 {
                uiView.selectRow(0, inComponent: 0, animated: false)
            }
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(selectedRPE: $selectedRPE, rpeValues: rpeValues)
    }
    
    class Coordinator: NSObject, UIPickerViewDelegate, UIPickerViewDataSource {
        @Binding var selectedRPE: Double?
        let rpeValues: [Double?]
        var isUserInteracting: Bool = false
        
        init(selectedRPE: Binding<Double?>, rpeValues: [Double?]) {
            _selectedRPE = selectedRPE
            self.rpeValues = rpeValues
        }
        
        func numberOfComponents(in pickerView: UIPickerView) -> Int {
            return 1
        }
        
        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
            return rpeValues.count
        }
        
        func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
            if let rpe = rpeValues[row] {
                // Show whole numbers without .0, and .5 for halves
                if rpe.truncatingRemainder(dividingBy: 1) == 0 {
                    return String(format: "%.0f", rpe)
                } else {
                    return String(format: "%.1f", rpe)
                }
            }
            return "—"
        }
        
        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            isUserInteracting = true
            selectedRPE = rpeValues[row]
            // Reset flag after a delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.isUserInteracting = false
            }
        }
    }
}

