//
//  PaceJamTabBar.swift
//  PaceJam_Rebuild
//

import SwiftUI

enum PJTab: Int {
    case workouts = 0
    case record = 1
    case you = 2
}

struct PaceJamTabBar: View {
    @Binding var selectedTab: PJTab

    private let tabs: [(PJTab, String, String)] = [
        (.workouts, "stopwatch.fill", "Guided Runs"),
        (.record,   "figure.run",    "Record"),
        (.you,      "chart.bar.fill", "You"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.0.rawValue) { tab, icon, label in
                VStack(spacing: 4) {
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: selectedTab == tab ? .bold : .regular))
                    Text(label)
                        .font(.custom("OwnersTRIALNarrow-Medium", size: 11))
                }
                .foregroundColor(selectedTab == tab ? .pjPink : .black.opacity(0.45))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                        selectedTab = tab
                    }
                }
            }
        }
        // Sliding selected-tab indicator behind the icons
        .background {
            GeometryReader { geo in
                let w = geo.size.width / 3
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.black.opacity(0.07))
                    .frame(width: w, height: geo.size.height)
                    .offset(x: CGFloat(selectedTab.rawValue) * w)
                    .animation(.spring(response: 0.3, dampingFraction: 0.75), value: selectedTab)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .padding(.horizontal, 28)
        .padding(.bottom, 16)
    }
}

#Preview {
    ZStack(alignment: .bottom) {
        GradientBackground()
        PaceJamTabBar(selectedTab: .constant(.record))
    }
    .ignoresSafeArea()
}
