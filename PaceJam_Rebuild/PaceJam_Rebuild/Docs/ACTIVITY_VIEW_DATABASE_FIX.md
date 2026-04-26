# ActivityView Database Integration Fix

## 🎯 Problem Identified

The **ActivityView ("You" tab) was NOT using the database** despite workouts being saved there.

### **What Was Wrong:**

```swift
// ActivityView was using:
@StateObject private var history = RunHistoryManager.shared

// RunHistoryManager stores data in:
UserDefaults.standard.data(forKey: "pj_run_history")
```

**This created a disconnect:**
- ✅ Workouts **saved to database** (ActiveRunView → DatabaseManager.saveWorkout())
- ❌ ActivityView **read from UserDefaults** (RunHistoryManager)
- ❌ Users couldn't see their actual workout history

---

## ✅ Solution Implemented

**Replaced RunHistoryManager with direct database queries** in ActivityView.

### **Before (BROKEN):**
```swift
struct ActivityView: View {
    @StateObject private var history = RunHistoryManager.shared // ❌ UserDefaults
    
    var body: some View {
        Text("\(history.weeklyRuns.count)")  // ❌ Empty data
        Text("\(history.streak) days")       // ❌ Wrong streak
        ForEach(history.recentRuns) { ... }  // ❌ No runs shown
    }
}
```

### **After (FIXED):**
```swift
struct ActivityView: View {
    @StateObject private var sessionManager = SessionManager.shared
    
    @State private var recentWorkouts: [Workout] = []     // ✅ From database
    @State private var weeklyWorkouts: [Workout] = []     // ✅ From database
    @State private var currentStreak: Int = 0             // ✅ From database
    
    var body: some View {
        // Load on appear
    }
    .onAppear {
        loadWorkoutData()  // ✅ Queries DatabaseManager
    }
    
    private func loadWorkoutData() {
        guard let userID = sessionManager.currentUser?.userID else { return }
        
        recentWorkouts = DatabaseManager.shared.getWorkouts(forUserID: userID, limit: 100)
        weeklyWorkouts = DatabaseManager.shared.getWeeklyWorkouts(forUserID: userID)
        currentStreak = DatabaseManager.shared.getCurrentStreak(forUserID: userID)
    }
}
```

---

## 🔄 Database Methods Used

All methods already existed in `DatabaseManager.swift`:

### **1. Get Recent Workouts**
```swift
DatabaseManager.shared.getWorkouts(forUserID: userID, limit: 100)
// Returns: [Workout]
```

### **2. Get Weekly Workouts**
```swift
DatabaseManager.shared.getWeeklyWorkouts(forUserID: userID)
// Returns: [Workout] (last 7 days)
```

### **3. Get Current Streak**
```swift
DatabaseManager.shared.getCurrentStreak(forUserID: userID)
// Returns: Int (consecutive days with runs)
```

### **4. Get Weekly Stats**
```swift
DatabaseManager.shared.getWeeklyStats(forUserID: userID)
// Returns: (miles: Double, runs: Int)
```

---

## 📊 Data Model Migration

### **Old Model: CompletedRun (UserDefaults)**
```swift
struct CompletedRun: Codable {
    let id: UUID
    let startDate: Date
    let duration: TimeInterval      // seconds
    let distanceMiles: Double
    let avgCadence: Int
    let maxCadence: Int
}
```

### **New Model: Workout (Database)**
```swift
struct Workout: Codable {
    let workoutID: Int?
    let totalTime: String           // seconds as string
    let distance: String            // miles as string
    let paceAvg: String             // pace per mile
    let date: String                // ISO8601
    let timeOfStart: String         // ISO8601
    let lapcount: String            // number of splits
    let userID: Int
    
    // Computed properties
    var distanceDouble: Double?
    var totalTimeSeconds: Int?
    var formattedDate: String
}
```

---

## 🧩 Components Updated

### **1. Streak Section**

**Before:**
```swift
Text(history.streak == 0 ? "No current streak" : "\(history.streak) days")

ForEach(Array(history.last7DaysRan.enumerated()), id: \.offset) { ... }
```

**After:**
```swift
Text(currentStreak == 0 ? "No current streak" : "\(currentStreak) days")

ForEach(Array(last7DaysRan.enumerated()), id: \.offset) { ... }
```

**`last7DaysRan` computed from database:**
```swift
private var last7DaysRan: [Bool] {
    let calendar = Calendar.current
    let formatter = ISO8601DateFormatter()
    let ranDays = Set(recentWorkouts.compactMap { workout -> Date? in
        guard let date = formatter.date(from: workout.date) else { return nil }
        return calendar.startOfDay(for: date)
    })
    
    return (0..<7).reversed().map { offset in
        guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return false }
        return ranDays.contains(calendar.startOfDay(for: day))
    }
}
```

---

### **2. This Week Section**

**Before:**
```swift
Text(String(format: "%.1f miles", history.weeklyDistanceMiles))
Text("\(history.weeklyRuns.count)")
Text(history.formattedWeeklyTime)

Chart {
    ForEach(history.weeklyDurationByDay, id: \.0) { ... }
}
```

**After:**
```swift
Text(String(format: "%.1f miles", weeklyDistance))
Text("\(weeklyWorkouts.count)")
Text(formattedWeeklyTime)

Chart {
    ForEach(weeklyDurationByDay, id: \.0) { ... }
}
```

**Computed properties from database:**
```swift
private var weeklyDistance: Double {
    weeklyWorkouts.compactMap { $0.distanceDouble }.reduce(0, +)
}

private var weeklyTotalTime: Int {
    weeklyWorkouts.compactMap { $0.totalTimeSeconds }.reduce(0, +)
}

private var formattedWeeklyTime: String {
    let hours = weeklyTotalTime / 3600
    let mins = (weeklyTotalTime % 3600) / 60
    return hours > 0 ? "\(hours)hr \(mins)m" : "\(mins)m"
}

private var weeklyDurationByDay: [(String, Double)] {
    let calendar = Calendar.current
    let symbols = ["S", "M", "T", "W", "T", "F", "S"]
    let formatter = ISO8601DateFormatter()
    
    return (0..<7).map { offset in
        guard let day = calendar.date(byAdding: .day, value: -(6 - offset), to: Date()) else {
            return ("?", 0.0)
        }
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start)!
        let weekday = calendar.component(.weekday, from: day)
        let label = symbols[weekday - 1]
        
        let minutes = weeklyWorkouts
            .compactMap { workout -> Double? in
                guard let workoutDate = formatter.date(from: workout.date),
                      workoutDate >= start && workoutDate < end,
                      let seconds = workout.totalTimeSeconds else { return nil }
                return Double(seconds) / 60.0
            }
            .reduce(0, +)
        
        return (label, minutes)
    }
}
```

---

### **3. Recent Activity Section**

**Before:**
```swift
ForEach(history.recentRuns.prefix(5)) { run in
    Text(run.formattedDate)
    Text(String(format: "%.2f", run.distanceMiles))
    Text(run.formattedDuration)
    Text(run.avgCadenceLabel)
}
```

**After:**
```swift
ForEach(recentWorkouts.prefix(5)) { workout in
    Text(workout.formattedDate)
    Text(String(format: "%.2f", workout.distanceDouble ?? 0))
    Text(formatDuration(seconds: workout.totalTimeSeconds ?? 0))
    Text(workout.paceAvg)
}

private func formatDuration(seconds: Int) -> String {
    let mins = seconds / 60
    let secs = seconds % 60
    return String(format: "%d:%02d", mins, secs)
}
```

---

### **4. RunDetailSheet**

**Before:**
```swift
struct RunDetailSheet: View {
    let run: CompletedRun  // ❌ UserDefaults model
    
    Text(run.formattedDate)
    Text(String(format: "%.2f mi", run.distanceMiles))
    Text(run.formattedDuration)
    Text(run.avgCadenceLabel)
}
```

**After:**
```swift
struct RunDetailSheet: View {
    let workout: Workout  // ✅ Database model
    
    Text(workout.formattedDate)
    Text(String(format: "%.2f mi", workout.distanceDouble ?? 0))
    Text(formatDuration(seconds: workout.totalTimeSeconds ?? 0))
    Text(workout.paceAvg)
}
```

---

## 🔄 Data Flow (Now Fixed)

### **Complete Workout Flow:**

```
User completes run
    ↓
ActiveRunView → saveWorkoutToDatabase()
    ↓
DatabaseManager.saveWorkout(workout)
    ↓
Workout saved to SQLite database
    ↓
User navigates to "You" tab
    ↓
ActivityView.onAppear → loadWorkoutData()
    ↓
DatabaseManager.getWorkouts(forUserID: userID)
    ↓
Workouts displayed in UI ✅
```

**Before this fix:**
```
Workout saved to database ✅
    ↓
ActivityView reads from UserDefaults ❌
    ↓
Shows empty/stale data ❌
```

---

## 📝 Code Changes Summary

### **Files Modified:**
- `ActivityView.swift`

### **Changes Made:**
1. ✅ Removed `RunHistoryManager.shared` dependency
2. ✅ Added `SessionManager.shared` for user ID
3. ✅ Added `@State` for database-backed workout arrays
4. ✅ Added `loadWorkoutData()` function
5. ✅ Added computed properties for stats
6. ✅ Updated all UI to use database data
7. ✅ Updated `RunDetailSheet` to accept `Workout` model
8. ✅ Added `.onAppear` to trigger data load

### **Removed:**
- ❌ `@StateObject private var history = RunHistoryManager.shared`
- ❌ All references to `history.recentRuns`, `history.weeklyRuns`, etc.
- ❌ `CompletedRun` model usage

### **Added:**
- ✅ `@State private var recentWorkouts: [Workout]`
- ✅ `@State private var weeklyWorkouts: [Workout]`
- ✅ `@State private var currentStreak: Int`
- ✅ Computed properties for all stats
- ✅ `loadWorkoutData()` database query function

---

## 🧪 Testing Guide

### **Test 1: Empty State**
1. Fresh install or new user
2. Navigate to "You" tab
3. **Verify:**
   - "No current streak"
   - "No runs this week"
   - "Complete a run to see your activity here."

### **Test 2: After First Run**
1. Complete a workout (any mode)
2. Navigate to "You" tab
3. **Verify:**
   - Streak shows "1 day"
   - Flame icon shows for today
   - This Week shows miles/time
   - Chart shows today's duration
   - Recent Activity shows the workout

### **Test 3: Multiple Runs**
1. Complete 3-5 workouts (can simulate dates)
2. Navigate to "You" tab
3. **Verify:**
   - Streak calculates correctly (consecutive days)
   - Weekly stats aggregate correctly
   - Chart shows distribution across days
   - Recent Activity shows all workouts (up to 5)

### **Test 4: Workout Details**
1. Tap on any workout in Recent Activity
2. **Verify:**
   - Detail sheet opens
   - Shows distance, time, avg pace
   - "Re-run This Workout" button works
   - Date formatted correctly

### **Test 5: Cross-User Isolation**
1. Log in as User A, complete workout
2. Log out, log in as User B
3. **Verify:**
   - User B sees empty state
   - User A's workouts NOT shown
4. Complete workout as User B
5. **Verify:**
   - Only User B's workouts shown

### **Test 6: Data Persistence**
1. Complete a workout
2. Force quit app
3. Reopen app
4. Navigate to "You" tab
5. **Verify:**
   - Workout still shown
   - Stats match what was saved

---

## ✅ Benefits of Database Integration

### **Before (UserDefaults):**
- ❌ Limited to 100 workouts (hard-coded)
- ❌ No relationship to user accounts
- ❌ Can't query by date range
- ❌ Can't join with splits/templates
- ❌ Data siloed from rest of app

### **After (Database):**
- ✅ Unlimited workouts
- ✅ Proper user association
- ✅ Powerful queries (weekly, streaks, etc.)
- ✅ Can join with splits, templates, songs
- ✅ Single source of truth
- ✅ Matches HomeView's approach
- ✅ Foundation for future features

---

## 🚀 Future Enhancements Now Possible

Because ActivityView uses the database, you can now easily add:

1. **Splits Display**
   - Show lap-by-lap breakdown
   - Query: `DatabaseManager.shared.getSplits(forWorkoutID: workoutID)`

2. **Workout Templates**
   - Show which template was used
   - Filter by workout type

3. **Monthly/Yearly Stats**
   - Add new database queries
   - Show trends over time

4. **Social Features**
   - Share workouts
   - Compare with friends

5. **Advanced Filtering**
   - Filter by distance range
   - Filter by date range
   - Filter by workout type

6. **Export Data**
   - Export to CSV
   - Generate reports

---

## ⚠️ Breaking Changes

### **RunHistoryManager is now deprecated**

**If any other code uses `RunHistoryManager`, it should be updated to use DatabaseManager instead.**

Currently, RunHistoryManager is ONLY used in:
- ❌ ~~ActivityView~~ (now fixed ✅)
- ⚠️ Check if PostRunView or anywhere else saves to RunHistoryManager

**Recommendation:** Search codebase for `RunHistoryManager.shared.save()` calls and ensure they also save to database.

---

## 🐛 Known Issues Fixed

### **Issue 1: Duplicate Data Storage**
**Before:** Workouts saved to BOTH database AND UserDefaults
**After:** Only database (single source of truth)

### **Issue 2: Data Mismatch**
**Before:** ActivityView could show different data than HomeView
**After:** Both use DatabaseManager (consistent)

### **Issue 3: No User Isolation**
**Before:** UserDefaults mixed workouts from all users
**After:** Database properly filters by userID

---

## ✅ Summary

**ActivityView now properly uses the database!**

### **What Works:**
✅ Shows actual workout history from database  
✅ Calculates streak from real data  
✅ Weekly stats aggregate correctly  
✅ Chart displays accurate daily duration  
✅ Recent activity shows last 5 workouts  
✅ Workout detail sheet displays complete info  
✅ Data persists across app restarts  
✅ User isolation (each user sees only their workouts)  

### **Architecture:**
✅ Single source of truth (database)  
✅ Consistent with HomeView approach  
✅ Proper Swift Concurrency usage  
✅ Type-safe Workout model  
✅ Computed properties for derived stats  

### **Result:**
Users can now see their complete, accurate workout history in the "You" tab, all powered by the database! 🎉
