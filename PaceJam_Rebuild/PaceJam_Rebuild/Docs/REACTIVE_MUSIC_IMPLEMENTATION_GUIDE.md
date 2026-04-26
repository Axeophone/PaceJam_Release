# Reactive Music Playback Implementation Guide

## Overview

The reactive music playback system has been refactored to properly handle all three music sources:
1. **Personal Playlist** - Plays user's selected Spotify playlist sequentially
2. **Tempo Chooses** - Automatically selects songs matching current pace/cadence
3. **Genre Selection** - Selects songs matching both current pace AND selected genre

## New Components

### 1. ReactiveMusicCoordinator.swift ✅
**Location:** `/repo/ReactiveMusicCoordinator.swift`

**Purpose:** Centralizes all reactive music logic for different music sources

**Key Methods:**
- `startReactiveMusic()` - Initializes music playback when run starts
- `reactToPaceChange(newPace:)` - Responds to cadence changes during run
- `reactToIntervalChange(targetBPM:)` - Responds to workout interval changes (Target mode)

**How it works:**
```swift
// On run start
await musicCoordinator.startReactiveMusic()

// When pace changes (Responsive mode)
await musicCoordinator.reactToPaceChange(newPace: currentSPM)

// When interval changes (Target mode)
await musicCoordinator.reactToIntervalChange(targetBPM: targetBPM)
```

### 2. Song.swift ✅
**Location:** `/repo/Song.swift`

**Purpose:** Defines the Song model with proper type conformance

**Key Features:**
- Identifiable (uses `spotifySongID` as id)
- Hashable (for Set operations)
- Computed `tempo` property (converts String `bpm` to Double?)

### 3. Updated SpotifyPlaybackManager.swift ✅
**New Methods Added:**
- `playContext(uri:)` - Plays a Spotify context (playlist, album, etc.)
- `playContextViaWebAPI(uri:)` - Web API fallback for context playback

## How Reactive Music Works

### Music Source: Personal Playlist

**Behavior:** Plays the selected playlist sequentially
**Implementation:**
```swift
private func startPlaylist() async {
    guard let playlist = setupState.selectedPlaylist else {
        print("⚠️ No playlist selected")
        await playbackManager.play()
        return
    }
    
    await playbackManager.playContext(uri: playlist.uri)
}
```

**Note:** Playlist playback does NOT react to pace changes - it just plays through normally.

### Music Source: Tempo Chooses

**Behavior:** Automatically selects songs matching current pace (±5 BPM)
**Implementation:**
1. On run start: Calculate initial pace from setup or current cadence
2. Query database for songs within ±5 BPM tolerance
3. Select random song from candidates (avoiding recently played)
4. When pace changes significantly (>5 BPM): Find new matching song

**Flow:**
```
User starts run
  → Calculate initial pace (from setup or cadence)
  → Query DB: getSongsForTempo(targetPace, tolerance: 5.0)
  → Pick random song (avoiding recent repeats)
  → Play song via SpotifyPlaybackManager
  
Cadence changes
  → If |newPace - lastMatchedBPM| > 5:
      → Query DB for new songs
      → Play new matching song
```

### Music Source: Genre Selection

**Behavior:** Selects songs matching BOTH current pace AND selected genre
**Implementation:**
1. Similar to "Tempo Chooses" but with additional genre filter
2. If no genre matches found: Falls back to tempo-only matching

**Flow:**
```
User starts run with genre "Pop"
  → Calculate initial pace
  → Query DB: getSongsForTempoAndGenre(targetPace, "Pop", tolerance: 5.0)
  → If results.isEmpty:
      → Fallback to getSongsForTempo(targetPace, tolerance: 5.0)
  → Pick random song
  → Play song
```

## Integration with ActiveRunView

### Changes Made:

1. **Added ReactiveMusicCoordinator:**
```swift
@StateObject private var musicCoordinator = ReactiveMusicCoordinator.shared
```

2. **Updated onAppear:**
```swift
.onAppear {
    workoutManager.startWorkout()
    if let workout = setupState.selectedWorkout {
        intervalManager.configure(with: workout)
    } else {
        intervalManager.reset()
    }
    Task {
        await playbackManager.refreshPlaybackState()
        // Start reactive music using coordinator
        await musicCoordinator.startReactiveMusic()
    }
}
```

3. **Updated onChange for SPM (Responsive Mode):**
```swift
.onChange(of: workoutManager.currentSPM) { _, newSPM in
    guard setupState.mode == .responsive, newSPM > 0 else { return }
    Task {
        await musicCoordinator.reactToPaceChange(newPace: newSPM)
    }
}
```

4. **Added onChange for Intervals (Target Mode):**
```swift
.onChange(of: intervalManager.currentSegmentIndex) { _, _ in
    guard setupState.mode == .target else { return }
    Task {
        let targetBPM = intervalManager.targetBPM
        await musicCoordinator.reactToIntervalChange(targetBPM: targetBPM)
    }
}
```

## Testing Guide

### Prerequisites:
1. Spotify account connected and authenticated
2. Library synced to database (`cacheSpotifyLibrary` called)
3. Songs analyzed with BPM data (`analyzeUnanalyzedSongs` called)

### Test Case 1: Personal Playlist
**Setup:**
1. Go to run setup
2. Select "Personal Playlist" as music source
3. Choose a playlist from your Spotify library
4. Start run

**Expected Behavior:**
- Selected playlist starts playing
- Music continues sequentially through playlist
- Pace changes do NOT affect music selection
- User can manually skip tracks with player controls

### Test Case 2: Tempo Chooses (Responsive Mode)
**Setup:**
1. Go to run setup
2. Select "Tempo Chooses" as music source
3. Set starting pace (e.g., 10:00/mile)
4. Start run

**Expected Behavior:**
- Song matching estimated initial pace starts playing
- When cadence detected: Song may change to match actual pace
- When pace increases/decreases by >5 BPM: New song selected
- Console logs show: "🎵 Playing: [Title] by [Artist] ([BPM] BPM) | Target: [Pace] BPM"

### Test Case 3: Tempo Chooses (Target Mode)
**Setup:**
1. Go to run setup
2. Select a workout template (e.g., "Tempo Run")
3. Select "Tempo Chooses" as music source
4. Start run

**Expected Behavior:**
- Song matches first interval's target BPM
- When interval changes: New song matching new target BPM
- Console logs show interval changes and corresponding music changes

### Test Case 4: Genre Selection
**Setup:**
1. Go to run setup
2. Select a genre (e.g., "Pop", "Rock", "Hip-Hop")
3. Start run

**Expected Behavior:**
- Song from selected genre matching pace starts playing
- Only songs from selected genre are played
- If no genre matches: Falls back to any genre matching tempo
- Console logs show: "🎵 Playing: [Title] by [Artist] ([BPM] BPM) [Genre] | Target: [Pace] BPM"

## Troubleshooting

### Problem: No music plays
**Possible Causes:**
1. No songs in database → Run library sync
2. No songs with BPM data → Run analysis
3. No songs matching pace/genre → Check database queries

**Debug:**
```swift
// Check library status
let stats = cacheManager.getAnalysisStats()
print("Library: \(stats.total) songs, \(stats.analyzed) analyzed (\(stats.percentage)%)")

// Check available songs at target pace
let candidates = cacheManager.getSongsForTempo(Double(pace), tolerance: 5.0)
print("Found \(candidates.count) songs at \(pace) BPM")
```

### Problem: Same songs repeat too often
**Solution:** The coordinator maintains a `recentlyPlayedTracks` set (max 20 songs) to avoid repeats. If library is small, repeats are inevitable.

**Adjustment:**
```swift
// In ReactiveMusicCoordinator.swift
private let maxRecentTracks = 50 // Increase for larger libraries
```

### Problem: Music doesn't change with pace
**Possible Causes:**
1. In Personal Playlist mode (working as intended)
2. Pace change < 5 BPM threshold
3. No songs available at new pace

**Debug:**
```swift
// Check if coordinator is reacting
.onChange(of: workoutManager.currentSPM) { old, new in
    print("Pace changed: \(old) → \(new)")
    // Should trigger reactToPaceChange if difference > 5
}
```

### Problem: Genre filter not working
**Possible Causes:**
1. Genre names don't match database values
2. Songs don't have genre data

**Debug:**
```swift
// Check genre data in songs
let allSongs = cacheManager.cachedTracks
let withGenre = allSongs.filter { $0.genre != nil }
print("Songs with genre: \(withGenre.count)/\(allSongs.count)")

// Check specific genre
let popSongs = cacheManager.getSongsForTempoAndGenre(170, genre: "pop", tolerance: 20)
print("Pop songs at ~170 BPM: \(popSongs.count)")
```

## Database Queries

The system uses these optimized database queries:

### Tempo-only query:
```sql
SELECT * FROM songs 
WHERE spotifyAccount_accountID = ? 
AND bpm IS NOT NULL 
AND CAST(bpm AS REAL) BETWEEN ? AND ?
```

### Tempo + Genre query:
```sql
SELECT * FROM songs 
WHERE spotifyAccount_accountID = ? 
AND bpm IS NOT NULL 
AND CAST(bpm AS REAL) BETWEEN ? AND ?
AND (LOWER(genre) LIKE ? OR LOWER(genre) LIKE ?)
```

## Performance Considerations

1. **In-Memory Cache:** Songs loaded from DB on first access, kept in memory
2. **Query Debouncing:** Pace must change by >5 BPM to trigger new query
3. **Recent Tracks Filter:** Client-side filtering (no DB query overhead)
4. **Async Playback:** All music operations use async/await to avoid blocking UI

## Next Steps

1. **Test with real data:** Ensure library is synced and analyzed
2. **Monitor console logs:** Watch for music selection messages
3. **Verify all modes:** Test all three music source types
4. **Check transitions:** Verify smooth transitions between songs and intervals
5. **Tune parameters:** Adjust tolerance and repeat-avoidance as needed

## Future Enhancements

1. **Smart Transitions:** Fade between songs or match beats
2. **Energy Matching:** Consider song energy/valence in addition to BPM
3. **Playlist Generation:** Create dynamic playlists from matches
4. **User Preferences:** Learn which songs work best for user
5. **Pre-buffering:** Load next likely song to reduce latency
