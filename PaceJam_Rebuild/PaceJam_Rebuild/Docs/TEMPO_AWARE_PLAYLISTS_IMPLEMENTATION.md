# Tempo-Aware Playlist Implementation

## 🎵 Overview
Implemented tempo-aware playlist playback where playlists are treated as a **pool of songs** that get filtered by the user's current running pace, rather than playing sequentially.

---

## ✅ What Was Implemented

### 1. **SpotifyPlaylistManager - Track Fetching** 

Added functionality to fetch and cache playlist tracks from Spotify API:

#### New Methods:

**`fetchPlaylistTracks(playlistID:)`**
```swift
func fetchPlaylistTracks(playlistID: String) async -> [SpotifyPlaylistTrack]
```
- Fetches all tracks from a Spotify playlist (up to 100 tracks)
- Calls Spotify API: `GET /v1/playlists/{id}/tracks`
- Automatically caches tracks to database
- Links songs to playlist via junction table
- Returns array of tracks for immediate use

**`cachePlaylistTracksToDatabase()`** (Private)
```swift
private func cachePlaylistTracksToDatabase(playlistID: String, tracks: [SpotifyPlaylistTrack], accountID: Int) async
```
- Converts Spotify tracks to `Song` structs
- Saves/updates songs in `songs` table
- Links songs to playlist via `playlists_has_songs` junction table
- Prints cache success count

**`getSongsForPlaylist()`**
```swift
func getSongsForPlaylist(_ playlistSpotifyID: String) -> [Song]
```
- Retrieves cached songs for a playlist from database
- Used to check if playlist tracks are already cached
- Returns empty array if playlist not found or not cached

#### New API Models:
```swift
struct PlaylistTracksResponse: Codable {
    let items: [PlaylistTrackItem]
}

struct PlaylistTrackItem: Codable {
    let track: SpotifyPlaylistTrack?
}

struct SpotifyPlaylistTrack: Codable {
    let id: String
    let name: String
    let artists: [SpotifyArtist]
}

struct SpotifyArtist: Codable {
    let name: String
}
```

---

### 2. **DatabaseManager - Junction Table Operations**

Added complete CRUD operations for `playlists_has_songs` junction table:

#### New Methods:

**`linkSongToPlaylist(songID:playlistID:)`**
```swift
func linkSongToPlaylist(songID: Int, playlistID: Int) -> Bool
```
- Creates many-to-many relationship between song and playlist
- Checks if link already exists (avoids duplicates)
- Inserts new record in `playlists_has_songs` table
- Returns success/failure

**`getSongsForPlaylist(playlistID:)`**
```swift
func getSongsForPlaylist(playlistID: Int) -> [Song]
```
- Retrieves all songs linked to a playlist
- Uses `INNER JOIN` on junction table
- Ordered alphabetically by title
- Returns full `Song` structs with tempo data

**`getSongsForPlaylistByTempo(playlistID:targetBPM:tolerance:)`**
```swift
func getSongsForPlaylistByTempo(playlistID: Int, targetBPM: Double, tolerance: Double) -> [Song]
```
- Retrieves songs for playlist filtered by BPM range
- Uses `INNER JOIN` + `WHERE tempo BETWEEN min AND max`
- Orders by closest match to target BPM
- Only returns songs with analyzed tempo data
- **Currently unused** (filtering done in coordinator for flexibility)

**`unlinkSongFromPlaylist(songID:playlistID:)`**
```swift
func unlinkSongFromPlaylist(songID: Int, playlistID: Int) -> Bool
```
- Removes link between song and playlist
- Useful for playlist management features (future)

**`clearPlaylistSongs(playlistID:)`**
```swift
func clearPlaylistSongs(playlistID: Int) -> Bool
```
- Removes all songs from a playlist
- Useful for refreshing playlist contents

---

### 3. **ReactiveMusicCoordinator - Tempo-Aware Playback**

Completely refactored playlist handling to support tempo matching:

#### Updated Properties:
```swift
private let playlistManager = SpotifyPlaylistManager.shared
```
- Added reference to playlist manager

#### Updated Logic:

**`shouldReactToPace`** - Now includes playlists
```swift
case .tempoChooses, .genre, .personalPlaylist:
    return true  // ✅ Playlists now react to pace changes
```

**`selectAndPlayInitialTrack()`** - Smart playlist handling
```swift
case .personalPlaylist:
    // Check if playlist tracks are cached
    let playlistSongs = playlistManager.getSongsForPlaylist(playlist.id)
    
    if playlistSongs.isEmpty {
        // Fetch and cache tracks on first use
        _ = await playlistManager.fetchPlaylistTracks(playlistID: playlist.id)
    }
    
    // Play from playlist pool matching tempo
    await selectAndPlayTrackFromPlaylist(playlist.id, targetPace: initialPace)
```

**`reactToPaceChange()`** - Checks for playlist mode
```swift
if case .personalPlaylist = setupState.musicSource,
   let playlist = setupState.selectedPlaylist {
    await selectAndPlayTrackFromPlaylist(playlist.id, targetPace: newPace)
} else {
    await selectAndPlayTrackForPace(newPace)
}
```

#### New Method:

**`selectAndPlayTrackFromPlaylist(playlistSpotifyID:targetPace:)`**
```swift
private func selectAndPlayTrackFromPlaylist(_ playlistSpotifyID: String, targetPace: Int) async
```

**Smart Tempo Matching:**
1. Gets playlist songs from database
2. Filters by tempo (±5 BPM tolerance)
3. If no matches, widens to ±10 BPM tolerance
4. If still no matches, plays any song from playlist with tempo data
5. Filters out recently played tracks (variety)
6. Randomly selects from matching pool
7. Plays selected track

**Fallback Strategy:**
- ±5 BPM → ±10 BPM → Any song with tempo → Error

**Console Output:**
```
🎵 Playing: Song Name by Artist (175 BPM) | Target: 178 BPM
⚠️ No songs in playlist match 165 BPM (even with ±10 BPM tolerance)
🎵 Playing random song from playlist (no tempo match)
```

---

## 🔄 Complete Data Flow

### First Time Using a Playlist:
```
User selects "Personal Playlist" → Picks "Running Hits"
    ↓
User starts run
    ↓
ReactiveMusicCoordinator.startReactiveMusic()
    ↓
selectAndPlayInitialTrack()
    ↓
playlistManager.getSongsForPlaylist("37i9dQZ...")
    → Returns [] (not cached yet)
    ↓
playlistManager.fetchPlaylistTracks("37i9dQZ...")
    → Spotify API call
    → Returns 50 tracks
    ↓
cachePlaylistTracksToDatabase()
    → Saves each song to songs table
    → Links to playlist via playlists_has_songs
    ↓
selectAndPlayTrackFromPlaylist(targetPace: 175)
    → Filters 50 songs → 8 songs match 170-180 BPM
    → Selects random song from 8
    → Plays track
```

### Subsequent Uses (Cached):
```
User selects same playlist
    ↓
User starts run
    ↓
playlistManager.getSongsForPlaylist("37i9dQZ...")
    → Returns 50 cached songs (instant!)
    ↓
selectAndPlayTrackFromPlaylist(targetPace: 175)
    → Filters 50 songs → 8 match
    → Plays track
    ↓
[During run] User's pace changes: 175 → 185 BPM
    ↓
reactToPaceChange(newPace: 185)
    → Cooldown check (30s passed? ✅)
    → BPM difference check (|185-175| = 10 > 5 ✅)
    → selectAndPlayTrackFromPlaylist(targetPace: 185)
    → Filters 50 songs → 6 match 180-190 BPM
    → Excludes recently played
    → Plays new track
```

---

## 🎯 Benefits

### User Experience
- **Before:** Playlist plays songs in order regardless of pace
- **After:** Playlist songs match your current running tempo
- **Result:** Natural, motivating music that syncs with your stride

### Flexibility
- Each playlist becomes a "genre" of music
- User can create pace-specific playlists (e.g., "Slow Run", "Sprint Mix")
- Combines curated song selection with reactive tempo matching

### Performance
- Playlist tracks cached after first fetch
- No Spotify API calls during runs (uses database)
- Instant tempo filtering from in-memory cache

### Variety
- Recently played tracking prevents repetition
- Random selection from matching pool
- Wider tolerance if strict matching fails

---

## 📊 Database Schema Usage

### Junction Table: `playlists_has_songs`
```sql
CREATE TABLE playlists_has_songs (
    playlists_playlistID INTEGER NOT NULL,
    songs_songID INTEGER NOT NULL,
    FOREIGN KEY (playlists_playlistID) REFERENCES playlists(playlistID),
    FOREIGN KEY (songs_songID) REFERENCES songs(songID)
)
```

**Example Data:**
| playlists_playlistID | songs_songID |
|---------------------|-------------|
| 5 | 123 |
| 5 | 124 |
| 5 | 125 |
| 6 | 123 | (Same song in multiple playlists)
| 6 | 200 |

### Query Pattern:
```sql
-- Get all songs for playlist with tempo filter
SELECT s.*
FROM songs s
INNER JOIN playlists_has_songs phs ON s.songID = phs.songs_songID
WHERE phs.playlists_playlistID = 5
  AND s.tempo BETWEEN 170 AND 180
ORDER BY ABS(s.tempo - 175) ASC
```

---

## 🧪 Testing Checklist

### Initial Playlist Selection
1. ✅ Select "Personal Playlist" in music source
2. ✅ Choose a playlist with 20+ songs
3. ✅ Start a run
4. ✅ Check console for "Fetching tracks for playlist: [name]"
5. ✅ Verify first song plays matching initial pace
6. ✅ Check database: `SELECT COUNT(*) FROM playlists_has_songs WHERE playlists_playlistID = X`

### Tempo Matching
1. ✅ Start run at slow pace (~160 BPM)
2. ✅ Verify slow-tempo song plays
3. ✅ Speed up to fast pace (~180 BPM)
4. ✅ Wait 30+ seconds (cooldown)
5. ✅ Verify song switches to faster tempo
6. ✅ Check console for target BPM vs actual BPM

### Cached Playlist
1. ✅ Use same playlist on second run
2. ✅ Verify no "Fetching tracks" message
3. ✅ Verify instant song playback
4. ✅ Confirm tempo matching still works

### Edge Cases
1. ✅ Use playlist with <10 songs
2. ✅ Use playlist where no songs have BPM data yet
3. ✅ Use playlist where no songs match current pace
4. ✅ Verify fallback behavior (widens tolerance → any song)

### Multiple Playlists
1. ✅ Select different playlist
2. ✅ Verify it fetches and caches independently
3. ✅ Switch back to first playlist
4. ✅ Verify original cache still works

---

## 🚀 Future Enhancements

### 1. Pre-Cache Popular Playlists (High Priority)
**Problem:** First use of a playlist requires API call during run start
**Solution:**
- Add "Prepare Playlist" button in playlist picker
- Pre-fetch and cache tracks before starting run
- Show cache status: "✅ 50 songs cached"

**Implementation:**
```swift
// In PlaylistPickerSheet
Button {
    Task {
        await playlistManager.fetchPlaylistTracks(playlistID: playlist.id)
    }
} label: {
    Image(systemName: "arrow.down.circle")
}
```

### 2. BPM Analysis for Playlist Songs (High Priority)
**Problem:** Newly cached songs don't have BPM data yet
**Solution:**
- After caching playlist tracks, trigger batch analysis
- Show analysis progress in UI
- Store BPM data for future runs

**Implementation:**
```swift
// In SpotifyPlaylistManager
await cachePlaylistTracksToDatabase(...)
await UserLibraryCacheManager.shared.analyzeUnanalyzedSongs(limit: 50)
```

### 3. Playlist Cache Management (Medium Priority)
Add a dedicated playlist management view:
- List all cached playlists
- Show cache status (songs cached, BPM analyzed)
- Manual refresh button per playlist
- Clear cache option

### 4. Smart Tolerance Adjustment (Low Priority)
Dynamically adjust BPM tolerance based on playlist size:
- Large playlist (50+ songs) → Use ±5 BPM (strict)
- Medium playlist (20-50 songs) → Use ±8 BPM
- Small playlist (<20 songs) → Use ±10 BPM (lenient)

### 5. Playlist Statistics (Low Priority)
Show useful metadata:
- "12 songs match your current pace (170-180 BPM)"
- "This playlist covers 140-190 BPM range"
- Tempo distribution histogram

### 6. Multi-Playlist Pool (Future)
Allow users to select multiple playlists:
- Combine songs from "Rock Workout" + "Pop Hits"
- Filter combined pool by tempo
- More variety during long runs

---

## ⚠️ Known Limitations

### 1. Spotify API Limit
- Playlist track endpoint returns max 100 tracks per request
- Playlists with 100+ tracks require pagination (not implemented)
- **Workaround:** Most playlists have <100 songs

### 2. BPM Analysis Delay
- Newly cached songs won't have BPM data immediately
- Requires separate analysis step (RapidAPI call)
- **Workaround:** Pre-cache and analyze before run

### 3. No Real-Time Sync
- If user modifies playlist in Spotify, cache becomes stale
- No automatic refresh mechanism
- **Workaround:** Manual refresh button (future feature)

### 4. Network Dependency
- First-time playlist fetch requires internet
- **Workaround:** Pre-cache playlists while on WiFi

---

## 📝 Console Output Reference

### Successful Flow:
```
📥 Fetching tracks for playlist: Running Hits
✅ Fetched 42 tracks from playlist 37i9dQZF1DXcBWI...
✅ Cached 42/42 tracks for playlist 37i9dQZF1DXcBWI...
🎵 Playing: Thunder by Imagine Dragons (174 BPM) | Target: 175 BPM
⏱️ Song change cooldown: 18s remaining (pace: 182 BPM)
🎵 Playing: Can't Hold Us by Macklemore (183 BPM) | Target: 182 BPM
```

### Edge Cases:
```
⚠️ No songs cached for playlist. Cannot match music to pace.
⚠️ No songs in playlist match 165 BPM (even with ±10 BPM tolerance)
🎵 Playing random song from playlist (no tempo match)
```

---

## ✅ Summary

Playlists are now **tempo-aware song pools** that dynamically filter based on your running pace! The implementation:

- ✅ Fetches and caches playlist tracks from Spotify
- ✅ Stores songs in database with playlist links
- ✅ Filters playlist songs by current BPM
- ✅ Falls back gracefully when no matches found
- ✅ Uses same cooldown/debounce logic as other modes
- ✅ Maintains recently played tracking for variety
- ✅ Works offline after initial cache

This gives users the best of both worlds:
- **Curated playlists** (handpicked songs)
- **Reactive tempo matching** (synced to pace)

Perfect for users who want control over their music selection while still benefiting from pace-adaptive playback! 🎉
