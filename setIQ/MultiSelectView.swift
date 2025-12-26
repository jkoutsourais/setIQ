import SwiftUI

struct MultiSelectView: View {
    let title: String
    let options: [String]
    @Binding var selectedItems: Set<String>
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        List {
            ForEach(options, id: \.self) { option in
                Button(action: {
                    if selectedItems.contains(option) {
                        selectedItems.remove(option)
                    } else {
                        selectedItems.insert(option)
                    }
                }) {
                    HStack {
                        Text(option.capitalized)
                        Spacer()
                        if selectedItems.contains(option) {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.blue)
                        }
                    }
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MultiSelectMuscleView: View {
    let title: String
    let options: [String]
    @Binding var selectedItems: Set<String>
    let excludedItems: Set<String>
    @Environment(\.dismiss) private var dismiss
    
    var filteredOptions: [String] {
        options.filter { !excludedItems.contains($0) }
    }
    
    var body: some View {
        List {
            ForEach(filteredOptions, id: \.self) { option in
                Button(action: {
                    if selectedItems.contains(option) {
                        selectedItems.remove(option)
                    } else {
                        selectedItems.insert(option)
                    }
                }) {
                    HStack {
                        Text(option.capitalized)
                        Spacer()
                        if selectedItems.contains(option) {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.blue)
                        }
                    }
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

