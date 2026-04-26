//
//  WorkoutSelectionView.swift
//  PaceJam_Rebuild
//

import SwiftUI
import Charts

struct WorkoutSelectionView: View {
    @Binding var navPath: NavigationPath
    @StateObject private var setupState = RunSetupState.shared
    @Environment(\.dismiss) private var dismiss

    @State private var selection: WorkoutOption? = nil
    @State private var showWorkoutPicker = false
    @State private var isNegativeSplits = true

    enum WorkoutOption: CaseIterable {
        case loadWorkout, splits
        var label: String {
            switch self {
            case .loadWorkout: return "Load Workout"
            case .splits:      return "Splits"
            }
        }
    }

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(spacing: 0) {
                HStack {
                    PJBackButton { dismiss() }
                    Spacer()
                }
                .padding(.horizontal, 32)
                .padding(.top, 12)

                Spacer()

                VStack(spacing: 16) {
                    // Card — auto-height to accommodate the chart
                    VStack(spacing: 14) {
                        Text("Select Workout")
                            .font(.custom("OwnersTRIAL-Bold", size: 22))
                            .foregroundColor(.black)

                        ForEach(WorkoutOption.allCases, id: \.self) { option in
                            SetupOptionButton(label: option.label, isSelected: selection == option) {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    selection = option
                                    if option == .loadWorkout {
                                        showWorkoutPicker = true
                                        setupState.selectedWorkout = nil
                                    } else {
                                        setupState.selectedWorkout = nil
                                        setupState.splitStartPace = isNegativeSplits ? 11.0 : 8.0
                                        setupState.splitEndPace   = isNegativeSplits ? 8.0  : 11.0
                                    }
                                }
                            }
                        }

                        // Content zone — workout preview or splits chart
                        if selection == .loadWorkout, let workout = setupState.selectedWorkout {
                            workoutPreview(workout)
                                .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
                        } else if selection == .splits {
                            splitsChartSection
                                .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(24)
                    .frame(minHeight: 380)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    // Button directly below card
                    Button { navPath.append("targetPace") } label: {
                        Text(continueButtonLabel)
                            .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.glass)
                    .clipShape(Capsule())
                    .opacity(canContinue ? 1 : 0.4)
                    .disabled(!canContinue)
                }
                .padding(.horizontal, 32)
                .animation(.easeInOut(duration: 0.2), value: selection)

                Spacer()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showWorkoutPicker) {
            WorkoutPickerSheet { workout in
                setupState.selectedWorkout = workout
                showWorkoutPicker = false
            }
        }
    }

    private var canContinue: Bool {
        switch selection {
        case .loadWorkout: return setupState.selectedWorkout != nil
        case .splits:      return true
        case nil:          return false
        }
    }

    private var continueButtonLabel: String {
        switch selection {
        case .loadWorkout:
            if let name = setupState.selectedWorkout?.name {
                return name.count > 22 ? "Load Workout" : "Load \(name)"
            }
            return "Choose a Workout"
        case .splits:
            return isNegativeSplits ? "Select Negative Splits" : "Select Positive Splits"
        case nil:
            return "Select and Continue"
        }
    }

    // MARK: - Splits Chart Section

    @ViewBuilder
    private var splitsChartSection: some View {
        VStack(spacing: 14) {

            // Negative / Positive toggle
            HStack(spacing: 0) {
                SplitToggleButton(label: "Negative", isSelected: isNegativeSplits) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isNegativeSplits = true
                        setupState.splitStartPace = 11.0
                        setupState.splitEndPace   = 8.0
                    }
                }
                SplitToggleButton(label: "Positive", isSelected: !isNegativeSplits) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isNegativeSplits = false
                        setupState.splitStartPace = 8.0
                        setupState.splitEndPace   = 11.0
                    }
                }
            }
            .padding(3)
            .glassEffect(.regular, in: Capsule())

            // Distance slider
            VStack(spacing: 5) {
                HStack {
                    Text("Distance")
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                        .foregroundColor(.black.opacity(0.55))
                    Spacer()
                    Text(String(format: "%.1f mi", setupState.splitMiles))
                        .font(.custom("OwnersTRIAL-Bold", size: 14))
                        .foregroundColor(.black)
                }
                Slider(value: $setupState.splitMiles, in: 1.0...13.1, step: 0.5)
                    .tint(Color.pjPink)
            }

            // Start / End pace steppers
            HStack {
                PaceStepperView(pace: $setupState.splitStartPace, label: "Start Pace")
                Spacer()
                PaceStepperView(pace: $setupState.splitEndPace, label: "End Pace")
            }
            .padding(.horizontal, 4)

            // Live chart
            paceChart
                .frame(height: 130)
                .animation(.easeInOut(duration: 0.25), value: setupState.splitStartPace)
                .animation(.easeInOut(duration: 0.25), value: setupState.splitEndPace)
                .animation(.easeInOut(duration: 0.25), value: setupState.splitMiles)
        }
        .padding(.top, 2)
    }

    private var paceChart: some View {
        let start = setupState.splitStartPace
        let end   = setupState.splitEndPace
        let miles = setupState.splitMiles
        // Negate so faster pace (lower number) renders higher on the chart
        let yLow  = -max(start, end) - 0.3
        let yHigh = -min(start, end) + 0.3

        let margin = max(miles * 0.08, 0.3)
        return Chart {
            // Line
            LineMark(x: .value("Miles", 0),     y: .value("Pace", -start))
            LineMark(x: .value("Miles", miles), y: .value("Pace", -end))
            ForEach(Array(stride(from: 0.0, through: miles, by: 1.0)), id: \.self) { mile in
                let t    = miles > 0 ? mile / miles : 0
                let pace = start + t * (end - start)
                PointMark(x: .value("Miles", mile), y: .value("Pace", -pace))
                    .foregroundStyle(Color.pjPink)
                    .symbolSize(28)
                    .annotation(position: .top, spacing: 3) {
                        Text(formatPace(pace))
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 8))
                            .foregroundColor(.black.opacity(0.45))
                    }
            }
        }
        .chartXScale(domain: -margin...(miles + margin))
        .chartYScale(domain: yLow...yHigh)
        .chartXAxis {
            AxisMarks(values: .stride(by: 1.0)) { value in
                AxisGridLine().foregroundStyle(Color.black.opacity(0.08))
                AxisValueLabel {
                    if let d = value.as(Double.self) {
                        Text(d == 0 ? "0 mi" : String(format: "%.0f", d))
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 9))
                            .foregroundColor(.black.opacity(0.4))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: .stride(by: 0.5)) { value in
                AxisGridLine().foregroundStyle(Color.black.opacity(0.08))
                AxisValueLabel {
                    if let d = value.as(Double.self) {
                        Text(formatPace(-d))
                            .font(.custom("OwnersTRIALNarrow-Medium", size: 9))
                            .foregroundColor(.black.opacity(0.4))
                    }
                }
            }
        }
        .chartPlotStyle { plot in
            plot.background(Color.black.opacity(0.04))
                .cornerRadius(8)
        }
    }

    // MARK: - Workout Preview

    @ViewBuilder
    private func workoutPreview(_ workout: WorkoutTemplate) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.pjPink.opacity(0.85))
                    .frame(width: 44, height: 44)
                Image(systemName: "figure.run")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.name)
                    .font(.custom("OwnersTRIAL-Bold", size: 14))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text("\(workout.milesLabel)  •  \(workout.timeLabel)")
                    .font(.custom("OwnersTRIAL-Medium", size: 11))
                    .foregroundColor(.white.opacity(0.7))
                Text(workout.type)
                    .font(.custom("OwnersTRIAL-Medium", size: 11))
                    .foregroundColor(.white.opacity(0.5))
            }
            Spacer()
            Button { showWorkoutPicker = true } label: {
                Text("Change")
                    .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.08))
        .cornerRadius(10)
    }

    private func formatPace(_ pace: Double) -> String {
        let clamped = Swift.max(0, pace)
        let minutes = Int(clamped)
        let seconds = Int((clamped - Double(minutes)) * 60)
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - Pace Stepper

private struct PaceStepperView: View {
    @Binding var pace: Double
    let label: String

    var body: some View {
        VStack(spacing: 5) {
            Text(label)
                .font(.custom("OwnersTRIALNarrow-Medium", size: 10))
                .foregroundColor(.black.opacity(0.45))
            Text(formattedPace)
                .font(.custom("OwnersTRIAL-Bold", size: 22))
                .foregroundColor(.black)
                .monospacedDigit()
            HStack(spacing: 10) {
                Button {
                    withAnimation(.easeInOut(duration: 0.1)) { pace = Swift.max(7.0, pace - 0.25) }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black.opacity(0.55))
                        .frame(width: 28, height: 28)
                        .background(Color.black.opacity(0.07))
                        .clipShape(Circle())
                }
                Button {
                    withAnimation(.easeInOut(duration: 0.1)) { pace = Swift.min(12.0, pace + 0.25) }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black.opacity(0.55))
                        .frame(width: 28, height: 28)
                        .background(Color.black.opacity(0.07))
                        .clipShape(Circle())
                }
            }
        }
    }

    private var formattedPace: String {
        let mins = Int(pace)
        let secs = Int((pace - Double(mins)) * 60)
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Split Toggle Button

private struct SplitToggleButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.custom("OwnersTRIALNarrow-Bold", size: 15))
                .foregroundColor(isSelected ? .white : .black.opacity(0.55))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isSelected ? AnyView(Capsule().fill(Color.pjPink)) : AnyView(Color.clear))
                .clipShape(Capsule())
        }
    }
}

// MARK: - Workout Picker Sheet

struct WorkoutPickerSheet: View {
    let onSelect: (WorkoutTemplate) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(WorkoutTemplate.library) { workout in
                Button {
                    onSelect(workout)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(workout.name)
                            .font(.custom("OwnersTRIAL-Bold", size: 16))
                            .foregroundColor(.black)
                        Text("\(workout.type)  •  \(workout.milesLabel)  •  \(workout.timeLabel)")
                            .font(.custom("OwnersTRIAL-Medium", size: 13))
                            .foregroundColor(.gray)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Choose a Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    WorkoutSelectionView(navPath: .constant(NavigationPath()))
}
