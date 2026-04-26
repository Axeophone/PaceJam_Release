# Code Deprecation Guide

## Files That Can Be Moved to Deprecated Folder

Now that `ReactiveMusicCoordinator.swift` is implemented, the following files have become obsolete or redundant:

---

## ✅ SAFE TO DEPRECATE

### 1. **AdaptiveMusicManager.swift** (also called AdaptiveMusicSelector.swift)
**Status:** 🔴 **OBSOLETE** - Fully replaced by ReactiveMusicCoordinator

**Why:**
- `ReactiveMusicCoordinator` does everything this file did, plus:
  - Cooldown timer
  - Repeat avoidance (Set-based)
  - Better initial pace calculation
  - Handles all 3 music sources (not just tempo/genre)
  - Personal playlist support

**Functionality now in:**
- `ReactiveMusicCoordinator.swift` → All song selection logic
- Methods `matchMusicToPace()` and `matchMusicToTargetBPM()` → Now `reactToPaceChange()` and `reactToIntervalChange()`

**Before deprecating:**
1. Remove `@StateObject private var adaptiveSelector = AdaptiveMusicSelector.shared` from `ActiveRunView.swift`
2. Confirm no other files reference `AdaptiveMusicSelector`

**Search command:**
```
Find references to: "AdaptiveMusicSelector" or "adaptiveSelector"
```

---

### 2. **OLD_UserLibraryCacheManager2.swift**
**Status:** 🟡 **ALREADY DEPRECATED** - File is commented out

**Why:**
- Entire file is already commented out
- Old disk-based caching system
- Replaced by database-backed `UserLibraryCacheManager.swift`

**Action:** Safe to move to deprecated folder immediately (already obsolete)

---

### 3. **Any other OLD_* files in your project**
**Status:** 🟡 **LIKELY DEPRECATED**

**Check for:**
- `OLD_*.swift` files
- Files with similar names to active files
- Commented-out entire files

**Action:** Move all `OLD_*` files to deprecated folder

---

## ⚠️ DO NOT DEPRECATE

### Files That Are Still Active:

#### **UserLibraryCacheManager.swift** ✅ ACTIVE
- Currently used by `ReactiveMusicCoordinator`
- Provides database query methods
- Manages in-memory song cache
- **Keep this file!**

#### **SpotifyPlaybackManager.swift** ✅ ACTIVE
- Used by `ReactiveMusicCoordinator` for playback
- Handles SDK and Web API
- **Keep this file!**

#### **DatabaseManager.swift** ✅ ACTIVE
- Used by `UserLibraryCacheManager`
- Core database operations
- **Keep this file!**

#### **TrackAnalysisManager.swift** ✅ ACTIVE
- Used for fetching BPM data from RapidAPI
- **Keep this file!**

#### All model files (Song.swift, User.swift, etc.) ✅ ACTIVE
- Used throughout the app
- **Keep all model files!**

---

## Step-by-Step Deprecation Process

### Step 1: Remove AdaptiveMusicSelector from ActiveRunView

**File:** `ActiveRunView.swift`

**Remove this line:**
```swift
@StateObject private var adaptiveSelector = AdaptiveMusicSelector.shared
```

**Current line 16:**
```swift
@StateObject private var adaptiveSelector = AdaptiveMusicSelector.shared
```

**After removal, should look like:**
```swift
struct ActiveRunView: View {
    @StateObject private var workoutManager = WorkoutManager.shared
    @StateObject private var playbackManager = SpotifyPlaybackManager.shared
    @StateObject private var setupState = RunSetupState.shared
    // ❌ REMOVED: @StateObject private var adaptiveSelector = AdaptiveMusicSelector.shared
    @StateObject private var intervalManager = WorkoutIntervalManager.shared
    @StateObject private var musicCoordinator = ReactiveMusicCoordinator.shared
```

---

### Step 2: Search for Other References

Run these searches in your project:

```
1. "AdaptiveMusicSelector"
2. "adaptiveSelector"
3. "matchMusicToPace"
4. "matchMusicToTargetBPM"
```

**If found in other files:**
- Replace with `ReactiveMusicCoordinator` equivalents
- Update method calls:
  - `adaptiveSelector.matchMusicToPace()` → `musicCoordinator.reactToPaceChange(newPace:)`
  - `adaptiveSelector.matchMusicToTargetBPM()` → `musicCoordinator.reactToIntervalChange(targetBPM:)`

---

### Step 3: Move Files to Deprecated Folder

Once references are removed, move these files:

```
✅ AdaptiveMusicManager.swift → deprecated/
✅ OLD_UserLibraryCacheManager2.swift → deprecated/
✅ Any other OLD_*.swift files → deprecated/
```

---

### Step 4: Test Build

After moving files:

1. Clean build folder: `Cmd + Shift + K`
2. Build project: `Cmd + B`
3. Fix any compilation errors
4. Run app and test reactive music

---

## Quick Reference: Old vs New

| Old System | New System |
|-----------|-----------|
| `AdaptiveMusicSelector.matchMusicToPace()` | `ReactiveMusicCoordinator.reactToPaceChange(newPace:)` |
| `AdaptiveMusicSelector.matchMusicToTargetBPM()` | `ReactiveMusicCoordinator.reactToIntervalChange(targetBPM:)` |
| `AdaptiveMusicSelector.lastMatchedTempo` | `ReactiveMusicCoordinator.lastMatchedBPM` |
| `AdaptiveMusicSelector.matchedTrack` | Handled internally by coordinator |
| No cooldown timer | ✅ 30-second cooldown timer |
| No repeat avoidance | ✅ Last 20 songs avoided |
| No playlist support | ✅ Full playlist support |

---

## Files to Keep (Active System)

```
✅ ReactiveMusicCoordinator.swift (NEW - main coordinator)
✅ UserLibraryCacheManager.swift (ACTIVE - database queries)
✅ SpotifyPlaybackManager.swift (ACTIVE - playback control)
✅ DatabaseManager.swift (ACTIVE - database operations)
✅ TrackAnalysisManager.swift (ACTIVE - BPM fetching)
✅ WorkoutManager.swift (ACTIVE - pace tracking)
✅ WorkoutIntervalManager.swift (ACTIVE - interval tracking)
✅ RunSetupState.swift (ACTIVE - config state)
✅ All model files (Song.swift, User.swift, etc.)
```

---

## Summary

### Can Deprecate Now:
1. ✅ `AdaptiveMusicManager.swift` (after removing from ActiveRunView)
2. ✅ `OLD_UserLibraryCacheManager2.swift` (already obsolete)
3. ✅ Any other `OLD_*.swift` files

### Must Keep:
1. ✅ `ReactiveMusicCoordinator.swift` (NEW)
2. ✅ `UserLibraryCacheManager.swift` (ACTIVE)
3. ✅ All manager classes (SpotifyPlaybackManager, DatabaseManager, etc.)
4. ✅ All model files

### Action Items:
1. Remove `adaptiveSelector` from `ActiveRunView.swift`
2. Search project for any other references
3. Move deprecated files to `deprecated/` folder
4. Clean build and test

---

## Verification Checklist

Before finalizing deprecation:

- [ ] `AdaptiveMusicSelector` removed from `ActiveRunView.swift`
- [ ] No compiler errors after removal
- [ ] Search shows no references to `AdaptiveMusicSelector`
- [ ] Search shows no references to `adaptiveSelector`
- [ ] App builds successfully
- [ ] Reactive music still works in testing
- [ ] No runtime crashes
- [ ] Files moved to `deprecated/` folder

---

## If Something Breaks

If you move a file and things break:

1. **Check compiler errors** - They'll tell you what's missing
2. **Search for the old class name** - Find where it's still referenced
3. **Replace with new equivalent** - Use mapping table above
4. **If stuck** - Move the file back temporarily and ask for help

The transition should be smooth since `ReactiveMusicCoordinator` is already working and `AdaptiveMusicSelector` is just sitting there unused in `ActiveRunView`.
