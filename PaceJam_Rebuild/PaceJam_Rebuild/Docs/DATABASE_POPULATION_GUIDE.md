# Database Population & Syncing Guide

## Problem
After implementing caching, your database is empty because the sync process needs to be triggered manually.

---

## ✅ Solutions Implemented

### 1. **Automatic First-Login Sync**

Added to `SpotifyAuthManager.finishLoginFlow()`:

```swift
// 8️⃣ Auto-sync library on first login (if cache is empty)
Task {
    let existingSongs = UserLibraryCacheManager.shared.cachedTracks.count
    let existingPlaylists = SpotifyPlaylistManager.shared.playlists.count
    
    if existingSongs == 0 {
        print("🔄 First login detected - syncing library...")
        await UserLibraryCacheManager.shared.syncLibraryFromSpotify()
    }
    
    if existingPlaylists == 0 {
        print("🔄 First login detected - syncing playlists...")
        await SpotifyPlaylistManager.shared.fetchPlaylists()
    }
}
```

**What This Does:**
- Checks if database is empty after login
- Automatically syncs songs and playlists from Spotify
- Only runs on first login (won't re-sync if you already have data)
- Runs in background (doesn't block UI)

**Console Output:**
```
🔄 First login detected - syncing library...
✅ Cached 347 new songs for accountID 1
🔄 First login detected - syncing playlists...
✅ Fetched 42 playlists from Spotify, cached 42
```

---

### 2. **Enhanced Debug Menu**

Updated `DebugViews.swift` with manual sync controls:

#### New Features:

**Quick Sync Actions:**
- 🎵 **Sync Songs from Spotify** - Fetches your saved tracks
- 📁 **Sync Playlists from Spotify** - Fetches your playlists
- 🎼 **Analyze Song BPMs (50)** - Fetches BPM data for 50 songs
- 🔄 **Full Refresh** - Does everything (sync + analyze)

**Cache Stats:**
- Shows number of cached songs
- Shows number of cached playlists
- Shows BPM analysis progress (e.g., "234/347 (67%)")

**All With:**
- Loading spinners while syncing
- Buttons disabled during operations
- Real-time progress updates

---

## 🚀 How to Populate Your Database

### Method 1: Fresh Login (Automatic)

1. **Delete the app** from your device/simulator
2. **Reinstall and run**
3. **Log in with Spotify**
4. **Wait** - watch console for sync messages
5. **Check** - songs and playlists will populate automatically

**Expected Time:**
- Songs: 10-30 seconds (depends on library size)
- Playlists: 2-5 seconds

---

### Method 2: Debug Menu (Manual)

1. **Open the app**
2. **Go to HomeView**
3. **Tap the ladybug icon** (bottom right, DEBUG builds only)
4. **Debug Menu opens**
5. **Tap "Sync Songs from Spotify"** (wait for completion)
6. **Tap "Sync Playlists from Spotify"** (wait for completion)
7. **Tap "Analyze Song BPMs (50)"** (optional, for tempo data)

**Or use:**
- **"Full Refresh"** button to do everything at once

---

### Method 3: LibrarySyncView (User-Friendly UI)

1. **Open Debug Menu**
2. **Tap "Library Sync View"**
3. **Use the UI buttons:**
   - Sync Library
   - Analyze Next 50 Songs
   - Full Refresh

This view shows a progress bar and more visual feedback.

---

## 📊 Verifying Your Data

### Check Cache Stats (Debug Menu)

After syncing, you should see:
```
Cached Songs: 347
Cached Playlists: 42
Songs with BPM: 234/347 (67%)
```

### Check Console Logs

**Songs Sync:**
```
✅ Loaded 347 songs from database
📊 Analysis: 0/347 songs have BPM data
```

**Playlists Sync:**
```
✅ Loaded 42 playlists from cache
```

**BPM Analysis:**
```
🔍 Analyzing 50 songs...
🎵 Fetched tempo: 128.0 BPM
✅ Analysis complete. Reloading cache...
```

### Check Database Directly

Use a SQLite browser (like DB Browser for SQLite):
1. Find your app's documents folder
2. Open `PaceJam.db`
3. Check tables:
   - `songs` - should have rows
   - `playlists` - should have rows

---

## ⏱️ Sync Times & Limits

### Songs (Spotify Library)
- **API Limit**: 50 songs per request
- **Your library**: Depends on how many songs you've saved
- **Time**: ~10-30 seconds for typical library (300-500 songs)
- **Rate Limiting**: Handled automatically by pagination

### Playlists
- **API Limit**: 50 playlists per request
- **Time**: ~2-5 seconds (most users have <50 playlists)
- **Rate Limiting**: Single request for most users

### BPM Analysis (RapidAPI)
- **Limit**: 50 songs per batch (configurable)
- **Rate Limit**: 200ms delay between requests (to avoid hitting limits)
- **Time**: ~10 seconds for 50 songs
- **Cost**: Uses RapidAPI calls (check your quota)

---

## 🐛 Troubleshooting

### "Cached 0 songs"
**Problem**: No songs synced
**Solutions:**
1. Check if you have songs saved in Spotify (heart icon)
2. Verify Spotify access token is valid
3. Check console for API errors
4. Try manually syncing from Debug Menu

### "No playlists found"
**Problem**: No playlists synced
**Solutions:**
1. Check if you have playlists in Spotify
2. Verify you're logged in to correct account
3. Check console for API errors
4. Try "Refresh Playlists" in Debug Menu

### "BPM analysis stuck"
**Problem**: Analysis not progressing
**Solutions:**
1. Check RapidAPI key is valid
2. Check RapidAPI quota/limits
3. Try smaller batch size (change limit parameter)
4. Check console for specific errors

### "Songs appear but no BPM data"
**Problem**: Songs cached but tempo is null
**Solutions:**
1. Run "Analyze Song BPMs" from Debug Menu
2. Be patient - analysis takes time (200ms per song)
3. Check RapidAPI status/limits
4. Some songs may not have tempo data available

---

## 🔄 Recommended Sync Strategy

### First Time Setup:
1. ✅ Log in (automatic sync happens)
2. ✅ Wait for songs to sync (~30 seconds)
3. ✅ Run BPM analysis in batches:
   - Tap "Analyze Song BPMs (50)" multiple times
   - Or use "Full Refresh" once

### Regular Usage:
- **Songs**: Sync weekly to get new saves
- **Playlists**: Sync monthly or when you create new ones
- **BPM Analysis**: Run as needed for new songs

### During Development:
- Use Debug Menu buttons for testing
- Check stats after each operation
- Monitor console for errors

---

## 📝 Console Output Reference

### Successful Sync
```
🔄 First login detected - syncing library...
✅ Cached 347 new songs for accountID 1
✅ Loaded 347 songs from database
📊 Analysis: 0/347 songs have BPM data

🔄 First login detected - syncing playlists...
✅ Playlist saved: Workout Mix (ID: 1)
✅ Playlist saved: Chill Vibes (ID: 2)
✅ Fetched 42 playlists from Spotify, cached 42
✅ Loaded 42 playlists from cache
```

### BPM Analysis
```
🔍 Analyzing 50 songs...
🎵 Fetched tempo: 128.0 BPM
🎵 Fetched tempo: 140.5 BPM
🎵 Fetched tempo: 175.0 BPM
...
✅ Analysis complete. Reloading cache...
✅ Loaded 347 songs from database
📊 Analysis: 50/347 songs have BPM data
```

### Errors to Watch For
```
⚠️ No active Spotify account set
❌ Failed to fetch saved tracks. Status: 401
⚠️ Failed to fetch tempo for track abc123
❌ Error fetching saved tracks: The operation couldn't be completed
```

---

## ✅ Summary

Your database is now set up to automatically populate! Here's what happens:

### On First Login:
1. ✅ Spotify authentication completes
2. ✅ Account saved to database
3. ✅ Cache managers initialized
4. ✅ **Songs auto-sync** (NEW!)
5. ✅ **Playlists auto-sync** (NEW!)
6. ✅ SDK connects for playback

### After First Login:
- Songs/playlists cached and ready
- Use Debug Menu for manual refreshes
- Use LibrarySyncView for BPM analysis
- Everything loads from cache instantly

### For Testing:
- Enhanced Debug Menu with sync buttons
- Real-time stats and progress indicators
- Clear console logging
- Easy to re-sync anytime

You're all set! Just log in and your database will populate automatically. Use the Debug Menu anytime you need to refresh or analyze more songs. 🎉
