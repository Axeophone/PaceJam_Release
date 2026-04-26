# Batch Song Analysis Feature - Guide

## What Was Added

A comprehensive **batch analysis system** that allows you to analyze ALL unanalyzed songs in your library in one session from the debug menu.

---

## Features Added

### 1. UserLibraryCacheManager.swift

#### New Published Properties:
```swift
@Published var analysisProgress: Double = 0.0
@Published var analysisStatus: String = ""
@Published var isAnalyzing: Bool = false
```

#### New Method: `batchAnalyzeAllSongs()`
- Analyzes **ALL** songs without BPM data
- Provides real-time progress updates
- Configurable API delay (respects rate limits)
- Shows current song being analyzed
- Tracks success/fail counts
- Can be cancelled mid-process

#### New Method: `cancelBatchAnalysis()`
- Stops ongoing batch analysis
- Cleans up state

---

### 2. DebugViews.swift

#### New Section: "Batch Analysis"
- Shows count of unanalyzed songs
- Shows estimated time for full analysis
- Opens dedicated batch analysis sheet

#### New View: `BatchAnalysisView`
- Full-screen sheet for batch analysis
- Real-time progress bar
- Configurable API delay (100-500ms)
- Estimated time calculation
- Start/Cancel/Done buttons
- Status messages showing current song

---

## How to Use

### Step 1: Open Debug Menu
1. Navigate to Settings or wherever your debug menu is accessible
2. Tap "Debug Menu" or similar

### Step 2: Check Analysis Status
In the **"Batch Analysis"** section, you'll see:
```
Songs Needing Analysis: 1547
Estimated time: ~51 minutes
```

### Step 3: Start Batch Analysis
1. Tap **"Batch Analyze All Songs"**
2. A sheet opens with settings:
   - **API Delay:** Slider from 100-500ms (default 200ms)
   - **Estimated Time:** Auto-calculated based on delay and song count
3. Tap **"Start Analysis"**

### Step 4: Monitor Progress
The view shows:
- Progress bar (0-100%)
- Current status: "Analyzing 543/1547: Song Title"
- Success/fail counts in console

### Step 5: Complete or Cancel
- **Cancel:** Tap "Cancel" button to stop mid-process
- **Complete:** When done, tap "Done" to close

---

## UI Elements

### Debug Menu View:
```
┌──────────────────────────────────────┐
│ Batch Analysis                       │
├──────────────────────────────────────┤
│ Songs Needing Analysis:        1547  │
│ Estimated time: ~51 minutes          │
│                                      │
│ 🔍 Batch Analyze All Songs           │
└──────────────────────────────────────┘
```

### Batch Analysis Sheet:
```
┌──────────────────────────────────────┐
│  Close                               │
├──────────────────────────────────────┤
│         🔍                           │
│     Batch Analysis                   │
│   1547 songs need analysis           │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ Progress            43%          │ │
│ │ ████████░░░░░░░░░░░░░░░░         │ │
│ │                                  │ │
│ │ Analyzing 635/1547:              │ │
│ │ Song Title Here                  │ │
│ └──────────────────────────────────┘ │
│                                      │
│ ┌──────────────────────────────────┐ │
│ │ 🛑 Cancel                        │ │
│ └──────────────────────────────────┘ │
└──────────────────────────────────────┘
```

---

## How It Works

### Process Flow:
```
1. User taps "Batch Analyze All Songs"
   ↓
2. Sheet opens with settings
   ↓
3. User adjusts API delay if desired (100-500ms)
   ↓
4. User taps "Start Analysis"
   ↓
5. For each unanalyzed song:
   ├─ Fetch BPM & genre from RapidAPI
   ├─ Update database
   ├─ Update progress (song X of Y)
   ├─ Wait configured delay (rate limiting)
   └─ Repeat
   ↓
6. Complete!
   ├─ Show success/fail counts
   └─ Update cache stats
```

### Progress Updates:
```swift
// Real-time updates:
analysisProgress = 0.43  // 43%
analysisStatus = "Analyzing 635/1547: Song Title"
isAnalyzing = true
```

### Rate Limiting:
```swift
// Configurable delay between API calls
delayMs: 200  // Default: 200ms = 5 calls/second

// Range: 100-500ms
// 100ms = 10 calls/second (faster, but may hit rate limits)
// 500ms = 2 calls/second (slower, but safer)
```

---

## Console Output Example

```
🔍 Starting batch analysis of 1547 songs...
⏱️  Estimated time: ~51 minutes
🔍 [1/1547] Analyzing: Song Title 1 by Artist 1
  ✅ BPM: 170
  ✅ Genre: pop
🔍 [2/1547] Analyzing: Song Title 2 by Artist 2
  ✅ BPM: 145
  ✅ Genre: rock
🔍 [3/1547] Analyzing: Song Title 3 by Artist 3
  ⚠️ No data returned
...
🔍 [1547/1547] Analyzing: Final Song by Final Artist
  ✅ BPM: 128
  ✅ Genre: electronic

✅ Batch analysis complete!
   📊 Success: 1502
   ⚠️  Failed: 45
   📈 Total: 1547
   
✅ Loaded 1833 songs from database
📊 Analysis: 1502/1833 songs have BPM data
```

---

## Settings & Configuration

### API Delay Slider:

| Value | Calls/Second | Use Case |
|-------|-------------|----------|
| 100ms | 10/sec | Fast, risk of rate limiting |
| 200ms | 5/sec | **Recommended default** |
| 300ms | 3.3/sec | Safer, slower |
| 500ms | 2/sec | Very safe, very slow |

### Time Estimates:

| Songs | 200ms delay | 300ms delay |
|-------|-------------|-------------|
| 100 | ~3 min | ~5 min |
| 500 | ~17 min | ~25 min |
| 1000 | ~33 min | ~50 min |
| 1500 | ~50 min | ~75 min |
| 2000 | ~67 min | ~100 min |

---

## Important Notes

### ⚠️ Keep App Open
- **Don't lock device** - iOS may suspend app
- **Don't switch apps** - Process may pause
- **Keep app in foreground** for best results
- Consider plugging in device

### ⚠️ Rate Limiting
- RapidAPI has rate limits (varies by plan)
- If you hit rate limit, increase delay
- Failed requests will be logged
- Can re-run analysis to catch failed songs

### ⚠️ Network Required
- Must have stable internet connection
- Wi-Fi recommended over cellular
- If connection drops, analysis pauses

### ✅ Can Cancel Anytime
- Progress is saved to database
- Already-analyzed songs won't be re-analyzed
- Can resume later by running again

---

## Troubleshooting

### Problem: Process feels slow
**Solution:** 
- Decrease API delay (but watch for rate limit errors)
- Default 200ms is balanced

### Problem: Many failed songs
**Possible causes:**
- Rate limit hit → Increase delay to 300-500ms
- Network issues → Check connection
- Song not in RapidAPI database → Normal, some songs missing

**Action:**
- Re-run analysis after waiting 5-10 minutes
- Only failed songs will be retried

### Problem: App suspended/process stopped
**Solution:**
- Keep device unlocked
- Keep app in foreground
- Plug in device to prevent sleep
- Close other apps to free memory

### Problem: Can't find songs to match pace later
**Check:**
1. Did batch analysis complete?
2. Check stats: "Songs with BPM" in debug menu
3. Look for error messages in console
4. Some songs may legitimately not have BPM data

---

## Advanced Usage

### Multiple Sessions:
You can run batch analysis multiple times:
- Only unanalyzed songs will be processed
- Previously analyzed songs are skipped
- Good for incremental analysis of large libraries

### Re-analyze Failed Songs:
1. Run batch analysis
2. Note failed count in console
3. Wait 5-10 minutes
4. Run again - only failed songs retry

### Custom Delay for Different Plans:
If you have premium RapidAPI plan:
- Can use faster delays (100-150ms)
- Process completes much faster
- Check your plan's rate limits

---

## Stats After Completion

### Debug Menu Shows:
```
Cache Stats
├─ Cached Songs: 1833
├─ Cached Playlists: 50
└─ Songs with BPM: 1502/1833 (82%)
                    ↑ Should increase after batch analysis
```

### Expected Coverage:
- **Good:** 70-80% of songs
- **Excellent:** 80-90% of songs
- **Maximum:** ~95% (some songs don't have data)

**Note:** Not all songs in RapidAPI database have BPM data, so 100% coverage is unlikely.

---

## Testing Recommendations

### Test 1: Small Batch First
1. Delete BPM data for 10 songs (via database debug view)
2. Run batch analysis with 200ms delay
3. Should complete in ~3 seconds
4. Verify all 10 get BPM data

### Test 2: Monitor Progress
1. Start batch analysis
2. Watch progress bar increase
3. Watch status update with song names
4. Verify real-time updates work

### Test 3: Cancel Mid-Process
1. Start batch analysis
2. Let it run for 30 seconds
3. Tap "Cancel"
4. Verify it stops gracefully
5. Check stats - partial progress saved

---

## Summary

✅ **Added to UserLibraryCacheManager:**
- `batchAnalyzeAllSongs(delayMs:)` method
- Progress tracking properties
- Cancel functionality

✅ **Added to DebugViews:**
- New "Batch Analysis" section
- Unanalyzed song count
- Time estimate
- Launch button

✅ **New BatchAnalysisView:**
- Full-screen sheet
- Progress bar and status
- Configurable API delay
- Start/Cancel/Done controls

✅ **Features:**
- Analyzes ALL unanalyzed songs
- Real-time progress updates
- Rate limit protection
- Can cancel anytime
- Saves progress continuously

Now you can sit down with your device, plug it in, launch the debug menu, and let it analyze all your songs in one go! 🎵
