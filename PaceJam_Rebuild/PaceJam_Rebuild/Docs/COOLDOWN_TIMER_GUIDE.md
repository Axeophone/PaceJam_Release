# Cooldown Timer - Quick Reference

## What Was Added

A **30-second cooldown timer** has been added to prevent songs from switching too rapidly during your run.

## How It Works

```
Song A playing at 165 BPM
  ↓
Pace changes to 172 BPM (difference = 7, triggers change)
  ↓
🆕 New Song B starts playing
  ↓
⏱️ 30-second cooldown timer starts
  ↓
Pace changes to 180 BPM (15 seconds later)
  ↓
🛑 BLOCKED - Only 15 seconds have passed
  ↓
Pace changes to 165 BPM (25 seconds later)
  ↓
🛑 BLOCKED - Only 25 seconds have passed
  ↓
Pace changes to 175 BPM (35 seconds later)
  ↓
✅ ALLOWED - More than 30 seconds have passed
  ↓
🆕 New Song C starts playing
```

## Console Logs

You'll now see these messages when cooldown prevents a change:

```
⏱️ Song change cooldown: 18s remaining (pace: 175 BPM)
⏱️ Song change cooldown: 12s remaining (pace: 178 BPM)
⏱️ Song change cooldown: 5s remaining (pace: 172 BPM)
🎵 Playing: [Song Name] by [Artist] (175 BPM) | Target: 175 BPM
```

## Adjusting the Cooldown

**Location:** `ReactiveMusicCoordinator.swift` (line ~18)

```swift
private let minimumSwitchInterval: TimeInterval = 30.0 // ← Change this value
```

### Recommended Values:

| Running Style | Cooldown Time | Why |
|--------------|---------------|-----|
| **Steady pace** | 45-60 seconds | Rarely need changes, longer songs |
| **Variable pace** | 30-40 seconds | Balanced responsiveness |
| **Interval training** | 20-30 seconds | More dynamic, needs faster response |
| **Fartlek/Speed work** | 15-20 seconds | Very dynamic pacing |

## Current Settings Summary

All adjustable parameters in one place:

```swift
// ReactiveMusicCoordinator.swift

// How many songs to avoid repeating
private let maxRecentTracks = 20

// Minimum time between song switches
private let minimumSwitchInterval: TimeInterval = 30.0

// Minimum BPM change to trigger switch (in reactToPaceChange method)
if bpmDifference < 5 { return }

// BPM tolerance for matching songs (in selectAndPlayTrackForPace method)
tolerance: 5.0
```

## Testing Tips

1. **Watch the console** - You'll see cooldown messages when switches are blocked
2. **Try extreme pace changes** - Sprint then walk to test if it triggers after cooldown
3. **Count seconds** - After a song change, wait 30s and change pace significantly
4. **Adjust if needed** - If 30s feels too long/short, change the value

## Example Test Run

```
0:00 - Start run at 160 SPM → Song A (160 BPM) ✅
0:45 - Speed up to 170 SPM → Song B (170 BPM) ✅ (first change, no cooldown yet)
1:00 - Speed up to 178 SPM → BLOCKED (only 15s passed)
1:20 - Slow to 165 SPM → Song C (165 BPM) ✅ (35s passed, allowed)
1:30 - Speed up to 172 SPM → BLOCKED (only 10s passed)
1:55 - Speed up to 178 SPM → Song D (178 BPM) ✅ (35s passed, allowed)
```

## Benefits

✅ **Prevents song interruption** - Songs get to play longer before switching
✅ **More natural experience** - Doesn't react to every small pace fluctuation
✅ **Still responsive** - When you do make a sustained pace change, it reacts after cooldown
✅ **Handles intervals** - Target mode still switches immediately on interval changes (no cooldown applied there)

## Important Notes

- **Cooldown only applies to Responsive mode** (tempo chooses / genre selection)
- **Target mode is NOT affected** - Interval changes trigger immediate song switches
- **First song has no cooldown** - When run starts, plays immediately
- **Cooldown resets between runs** - Each new run starts fresh

## Fine-Tuning Guide

### If songs still change too often:
1. Increase cooldown: `40.0` or `45.0`
2. Increase BPM threshold: Change `< 5` to `< 7` or `< 8`

### If songs don't change when you want:
1. Decrease cooldown: `20.0` or `25.0`
2. Decrease BPM threshold: Change `< 5` to `< 3`

### Sweet spot for most runners:
```swift
private let minimumSwitchInterval: TimeInterval = 30.0
// AND
if bpmDifference < 5 { return }
```

This gives you:
- Song changes every 30+ seconds minimum
- Only when pace changes by 5+ BPM
- Good balance of responsiveness and stability
