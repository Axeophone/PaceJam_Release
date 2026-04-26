//
//  WorkoutDetailSheet.swift
//  PaceJam_Rebuild
//
//  Shared sheet shown when a user taps "Details" on any workout card.
//

import SwiftUI

struct WorkoutDetailSheet: View {
    let workout: WorkoutTemplate
    /// Called when the user taps "Load Workout". If nil, the button just sets selectedWorkout and dismisses.
    var onLoad: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    // Group consecutive segments that share the same repeatCount > 1 into sets
    private struct SegmentGroup: Identifiable {
        let id = UUID()
        let segments: [WorkoutSegment]
        let repeatCount: Int
        var isSet: Bool { repeatCount > 1 }
    }

    private var groups: [SegmentGroup] {
        var result: [SegmentGroup] = []
        var i = 0
        let segs = workout.segments
        while i < segs.count {
            let seg = segs[i]
            if seg.repeatCount > 1 {
                var groupSegs = [seg]
                var j = i + 1
                while j < segs.count && segs[j].repeatCount == seg.repeatCount {
                    groupSegs.append(segs[j])
                    j += 1
                }
                result.append(SegmentGroup(segments: groupSegs, repeatCount: seg.repeatCount))
                i = j
            } else {
                result.append(SegmentGroup(segments: [seg], repeatCount: 1))
                i += 1
            }
        }
        return result
    }

    var body: some View {
        ZStack {
            Color(UIColor.systemGray6).ignoresSafeArea()

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.black)
                            .frame(width: 30, height: 30)
                            .background(Color.white.opacity(0.8))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 20)

                VStack(alignment: .leading, spacing: 6) {
                    Text(workout.name)
                        .font(.custom("OwnersTRIAL-Bold", size: 32))
                        .foregroundColor(.black)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(workout.type)
                        .font(.custom("OwnersTRIAL-Medium", size: 16))
                        .foregroundColor(.black.opacity(0.55))
                    Text("\(workout.milesLabel)  •  \(workout.timeLabel)")
                        .font(.custom("OwnersTRIAL-Bold", size: 16))
                        .foregroundColor(.black)
                }
                .padding(.horizontal, 28)

                Divider().padding(.horizontal, 28)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(groups) { group in
                            if group.isSet {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 6) {
                                        Text("×\(group.repeatCount)")
                                            .font(.custom("OwnersTRIALNarrow-Bold", size: 13))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Color.pjPink)
                                            .clipShape(Capsule())
                                        Text("REPEAT")
                                            .font(.custom("OwnersTRIALNarrow-Bold", size: 12))
                                            .foregroundColor(.black.opacity(0.4))
                                        Text(String(format: "%.2f mi per set", group.segments.reduce(0) { $0 + $1.distanceMiles }))
                                            .font(.custom("OwnersTRIALNarrow-Medium", size: 12))
                                            .foregroundColor(.black.opacity(0.35))
                                    }

                                    HStack(alignment: .top, spacing: 10) {
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(Color.pjPink.opacity(0.45))
                                            .frame(width: 3)

                                        VStack(alignment: .leading, spacing: 8) {
                                            ForEach(group.segments) { seg in
                                                SegmentRow(seg: seg, showTotal: false)
                                            }
                                        }
                                    }
                                }
                            } else {
                                SegmentRow(seg: group.segments[0], showTotal: false)
                            }
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom, 16)
                }

                Button {
                    RunSetupState.shared.selectedWorkout = workout
                    RunSetupState.shared.mode = .target
                    if let onLoad {
                        dismiss()
                        onLoad()
                    } else {
                        dismiss()
                    }
                } label: {
                    Text("Load Workout")
                        .font(.custom("OwnersTRIALNarrow-Bold", size: 22))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.pjPink)
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 32)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

private struct SegmentRow: View {
    let seg: WorkoutSegment
    let showTotal: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(seg.intensity.color)
                .frame(width: 9, height: 9)
                .padding(.top, 4)

            Text(seg.name)
                .font(.custom("OwnersTRIAL-Medium", size: 14))
                .foregroundColor(.black.opacity(0.85))

            Spacer()

            Text(String(format: "%.2f mi", showTotal ? seg.totalDistance : seg.distanceMiles))
                .font(.custom("OwnersTRIAL-Medium", size: 13))
                .foregroundColor(.black.opacity(0.55))
        }
    }
}

#Preview {
    if let workout = WorkoutTemplate.library.first {
        WorkoutDetailSheet(workout: workout)
    }
}
