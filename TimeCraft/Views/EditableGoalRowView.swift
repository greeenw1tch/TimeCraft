import SwiftUI

struct EditableGoalRowView: View {
    @Binding var goal: Goal
    var onSave: (Goal) -> Void
    var onDelete: () -> Void

    @State private var isEditingName: Bool = false
    @State private var editingName: String = ""
    @State private var showingColorPicker: Bool = false
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                // Drag Handle
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondaryText)
                    .frame(width: 16, height: 16)
                
                // Color Dot and Color Picker
                Circle()
                    .fill(goal.color)
                    .frame(width: 24, height: 24)
                    .padding(2)
                    .contentShape(Circle())
                    .onTapGesture {
                        showingColorPicker = true
                    }
                    .popover(isPresented: $showingColorPicker) {
                        ColorSwatchView(selectedColorHex: Binding(
                            get: { goal.colorHex },
                            set: { (newHex: String) in
                                var updatedGoal = goal
                                updatedGoal.colorHex = newHex
                                onSave(updatedGoal)
                            }
                        ), onColorSelected: { _ in })
                    }

                VStack(alignment: .leading, spacing: 4) {
                    // Goal Name (Text or TextField)
                    if isEditingName {
                        HStack(spacing: 8) {
                            TextField("Название задачи", text: $editingName)
                                .font(.appFont(size: 16, weight: .medium))
                                .textFieldStyle(.plain)
                                .focused($isTextFieldFocused)
                                .onSubmit {
                                    saveNameChange()
                                }

                            Button(action: saveNameChange) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.green)
                                    .frame(width: 28, height: 28)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .transition(.opacity)
                        }
                    } else {
                        Text(goal.name)
                            .font(.appFont(size: 16, weight: .medium))
                            .foregroundColor(.primaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                editingName = goal.name
                                isEditingName = true
                                // Focus the text field after a brief delay to ensure the view has updated
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                    isTextFieldFocused = true
                                }
                            }
                    }

                    // Today's stopwatch elapsed time
                    Text("Сегодня: \(formatStopwatchTime(goal.todayProgress))")
                        .font(.appCaption.monospacedDigit())
                        .foregroundColor(.secondaryText)
                }

                Spacer()
                
                // Delete Button
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(.destructiveAction)
                        .opacity(0.7)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            
            Divider()
                .padding(.leading)
        }
        .onChange(of: isEditingName) { editing in
            if !editing {
                isTextFieldFocused = false
            }
        }
    }
    
    private func saveNameChange() {
        var updatedGoal = goal
        updatedGoal.name = editingName
        onSave(updatedGoal)
        isEditingName = false
    }
}

// Preview
struct EditableGoalRowView_Previews: PreviewProvider {
    static var previews: some View {
        @State var sampleGoal = Goal(
            name: "Deep Work",
            targetDuration: 2 * 3600,
            elapsedTime: 30 * 60,
            colorHex: Color.deepWorkColor.toHex() ?? "#5E5CE6",
            iconName: "brain.head.profile"
        )

        EditableGoalRowView(goal: $sampleGoal, onSave: { updatedGoal in
            print("Preview: Save \(updatedGoal.name)")
        }, onDelete: {
            print("Preview: Delete goal")
        })
        .padding()
        .background(Color.appBackground)
    }
} 