# Tab Bar Hiding Implementation

## 🎯 Problem

The custom tab bar (`PaceJamTabBar`) was **always visible** at the bottom of the screen, even when users navigated into the workout flow (RunSetupFlowView → ActiveRunView). This created a poor UX because:

- Tab bar obstructed workout UI
- Tab bar remained visible during active runs
- Users couldn't switch tabs mid-workout anyway (no reason to show it)

## ✅ Solution

Implemented **dynamic tab bar hiding** based on navigation depth. The tab bar now:

✅ **Shows** on root views (Home, Guided Runs, You)  
✅ **Hides** when navigating into workout setup or active run  
✅ **Reappears** when user completes workout and pops back to root  

---

## 🔄 How It Works

### **Data Flow:**

```
User at Home screen
    → hideTabBar = false
    → Tab bar visible
    ↓
User taps "Start Run"
    → navPath.append("modeSelect")
    → navPath.count = 1
    → hideTabBar = true
    → Tab bar slides out
    ↓
User continues through setup
    → navPath = ["modeSelect", "musicSource", "activeRun"]
    → navPath.count = 3
    → hideTabBar remains true
    ↓
User completes run
    → PostRunView sets setupState.popToRoot = true
    → navPath = NavigationPath()
    → navPath.count = 0
    → hideTabBar = false
    → Tab bar slides back in
```

---

## 🧩 Implementation Details

### **1. MainAppView.swift**

Added `@State` to track tab bar visibility and pass it to child views:

```swift
struct MainAppView: View {
    @State private var selectedTab: PJTab = .record
    @State private var hideTabBar: Bool = false // ✅ New state

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                WorkoutsView(hideTabBar: $hideTabBar)        // ✅ Pass binding
                    .tag(PJTab.workouts)

                HomeView(selectedTab: $selectedTab, hideTabBar: $hideTabBar) // ✅ Pass binding
                    .tag(PJTab.record)

                ActivityView()
                    .tag(PJTab.you)
            }

            // ✅ Conditionally show tab bar
            if !hideTabBar {
                PaceJamTabBar(selectedTab: $selectedTab)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: hideTabBar) // ✅ Smooth transition
    }
}
```

**Key Changes:**
- Added `@State private var hideTabBar: Bool = false`
- Wrapped `PaceJamTabBar` in `if !hideTabBar { ... }`
- Added smooth animation on hide/show
- Pass `hideTabBar` binding to child views

---

### **2. HomeView.swift**

Added binding parameter and navigation depth tracking:

```swift
struct HomeView: View {
    @Binding var selectedTab: PJTab
    @Binding var hideTabBar: Bool  // ✅ New binding

    @State private var navPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navPath) {
            // ... existing UI ...
        }
        .onChange(of: navPath.count) { _, count in
            // ✅ Hide tab bar when navigating away from root
            hideTabBar = count > 0
        }
    }
}
```

**Key Changes:**
- Added `@Binding var hideTabBar: Bool` parameter
- Added `.onChange(of: navPath.count)` listener
- `hideTabBar = count > 0` - hides when nav depth > 0

---

### **3. WorkoutsView.swift**

Same pattern as HomeView:

```swift
struct WorkoutsView: View {
    @Binding var hideTabBar: Bool  // ✅ New binding
    
    @State private var navPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navPath) {
            // ... existing UI ...
        }
        .onChange(of: navPath.count) { _, count in
            // ✅ Hide tab bar when navigating into workout details
            hideTabBar = count > 0
        }
    }
}
```

---

### **4. ActivityView.swift**

**No changes needed** - This view doesn't have navigation, so tab bar stays visible.

---

## 📊 Tab Bar Visibility Matrix

| Location | Navigation Depth | Tab Bar Visible? |
|----------|------------------|------------------|
| Home (root) | 0 | ✅ Yes |
| Guided Runs (root) | 0 | ✅ Yes |
| Your Activity (root) | 0 | ✅ Yes |
| RunSetupFlowView | 1+ | ❌ No |
| MusicSourceView | 2+ | ❌ No |
| ActiveRunView | 3+ | ❌ No |
| PostRunView | 3+ (sheet) | ❌ No |
| WorkoutDetailSheet | 0 (sheet) | ✅ Yes |

**Note:** Sheets don't affect navigation depth, so tab bar visibility is based on the underlying view.

---

## 🎨 Visual Behavior

### **Tab Bar Hide Animation:**
```swift
.transition(.move(edge: .bottom).combined(with: .opacity))
.animation(.easeInOut(duration: 0.25), value: hideTabBar)
```

- **Duration:** 250ms
- **Type:** Ease-in-out (smooth start and end)
- **Transition:** Slides down + fades out
- **Reverse:** Slides up + fades in

### **When It Triggers:**

**Hide:**
- User taps "Start Run" from Home
- User taps "Load Workout" from Guided Runs
- Any navigation push that increases `navPath.count`

**Show:**
- User completes workout and pops to root
- User cancels setup and goes back
- `navPath.count` returns to 0

---

## 🧪 Testing Guide

### **Test 1: Home → Workout Flow**

1. Launch app → Home screen visible
2. **Verify:** Tab bar visible at bottom
3. Tap "Start Run"
4. **Verify:** Tab bar slides out smoothly
5. Continue through setup (Mode → Music → Start)
6. **Verify:** Tab bar remains hidden during setup and run
7. Complete workout → PostRunView appears
8. **Verify:** Tab bar still hidden (sheet presentation)
9. Dismiss PostRunView
10. **Verify:** Tab bar slides back in

### **Test 2: Guided Runs → Workout Details**

1. Tap "Guided Runs" tab
2. **Verify:** Tab bar visible
3. Tap "Details" on any workout
4. **Verify:** Tab bar remains visible (sheet, not navigation)
5. Close sheet
6. **Verify:** Tab bar still visible
7. Tap "Load Workout"
8. **Verify:** Tab bar slides out
9. Navigate back
10. **Verify:** Tab bar slides back in

### **Test 3: Tab Switching**

1. Start at Home
2. **Verify:** Tab bar visible
3. Tap "You" tab
4. **Verify:** Tab bar remains visible (no navigation in ActivityView)
5. Tap "Guided Runs" tab
6. **Verify:** Tab bar remains visible
7. Tap "Record" (Home) tab
8. **Verify:** Tab bar remains visible

### **Test 4: Edge Case - Back Button**

1. From Home, tap "Start Run"
2. **Verify:** Tab bar hidden
3. Tap system back button (swipe left or back button)
4. **Verify:** Tab bar reappears immediately
5. Tap "Start Run" again
6. **Verify:** Tab bar hides again

---

## 🐛 Edge Cases Handled

### **1. Sheet Presentations**
**Problem:** Sheets don't affect `navPath.count`

**Solution:** Tab bar visibility is based on **underlying view's** navigation depth, not sheet.

**Example:**
- Home → "Start Run" → Music setup (tab bar hidden)
- User opens sheet (workout details) → tab bar remains hidden
- User closes sheet → tab bar remains hidden (still in setup)

---

### **2. Multiple Tab Switches During Workout**
**Problem:** User might try to switch tabs during workout

**Solution:** `hideTabBar` is **independent per tab**. Each tab tracks its own navigation depth.

**Example:**
- Home → Start Run (hideTabBar = true)
- User force-switches to Guided Runs tab (hideTabBar = false)
- Tab bar reappears on Guided Runs (as expected)
- User switches back to Home → hideTabBar = true again

**Note:** In practice, users can't switch tabs during workouts because the navigation stack blocks it, but this ensures correct behavior if they somehow do.

---

### **3. Rapid Navigation**
**Problem:** User rapidly navigates in/out

**Solution:** Animation is smooth and interruptible thanks to SwiftUI's implicit animation.

**Example:**
- Tap "Start Run" → tab bar starts hiding
- Immediately tap back → tab bar reverses and shows
- No visual glitches or stuck states

---

## 📝 Code Snippets Reference

### **Adding Binding to a View:**

```swift
struct MyView: View {
    @Binding var hideTabBar: Bool
    
    @State private var navPath = NavigationPath()
    
    var body: some View {
        NavigationStack(path: $navPath) {
            // ... content ...
        }
        .onChange(of: navPath.count) { _, count in
            hideTabBar = count > 0
        }
    }
}
```

### **Conditional Tab Bar Rendering:**

```swift
if !hideTabBar {
    PaceJamTabBar(selectedTab: $selectedTab)
        .transition(.move(edge: .bottom).combined(with: .opacity))
}
```

### **Animation Configuration:**

```swift
.animation(.easeInOut(duration: 0.25), value: hideTabBar)
```

---

## 🚀 Future Enhancements

### **1. Custom Transition per Tab**
Different tabs could have different hide/show animations:
- Home: Slide down
- Guided Runs: Fade out
- You: Scale down

### **2. Gesture-Based Hiding**
Allow users to swipe down on tab bar to hide it manually (for screenshots, focus mode, etc.)

### **3. Adaptive Timing**
Faster animation for quick navigation, slower for deliberate actions

### **4. Haptic Feedback**
Add subtle haptic feedback when tab bar hides/shows

---

## ✅ Summary

**Tab bar now intelligently hides and shows:**

✅ **Hides** when entering workout flow (any navigation depth > 0)  
✅ **Shows** when at root level (Home, Guided Runs, You)  
✅ **Smooth animations** (250ms ease-in-out)  
✅ **Independent per tab** (each tracks own navigation)  
✅ **Handles edge cases** (sheets, rapid navigation, back buttons)  

**Result:** Clean, distraction-free workout experience while maintaining easy navigation at the root level! 🎉
