# Migrating to Spotify iOS SDK for Playback Control

## Current Problem

You're making **Web API calls** for every playback action:
- `play()` → `PUT /v1/me/player/play`
- `pause()` → `PUT /v1/me/player/pause`
- `next()` → `POST /v1/me/player/next`
- `previous()` → `POST /v1/me/player/previous`
- `refreshPlaybackState()` → `GET /v1/me/player`

**Issues with this approach:**
1. ❌ Every action requires a network round-trip (200-500ms latency)
2. ❌ Subject to Spotify API rate limits
3. ❌ Doesn't work offline or with poor connection
4. ❌ Requires constant token refresh
5. ❌ No real-time state updates (have to poll)

---

## Solution: Use Spotify iOS SDK (App Remote)

You already have `SpotifyRemote.swift` set up with the iOS SDK, but it's not connected! The iOS SDK provides:
- ✅ Direct control of Spotify app on device
- ✅ Real-time state updates via delegate callbacks
- ✅ No rate limiting issues
- ✅ Works offline (as long as songs are downloaded)
- ✅ Native performance (<10ms response time)
- ✅ Automatic player state synchronization

---

## Implementation Plan

### Phase 1: Connect SpotifyRemote on Login
### Phase 2: Refactor SpotifyPlaybackManager to use iOS SDK
### Phase 3: Handle Edge Cases

---

## Phase 1: Connect SpotifyRemote on Login

**Current State:**
- `SpotifyRemote` exists but is never connected
- `connect()` method takes an access token but is never called

**Fix:**
Add connection logic to `SpotifyAuthManager.finishLoginFlow()`

---

## Phase 2: Refactor SpotifyPlaybackManager

**Strategy:**
Create a hybrid approach that uses iOS SDK when available, falls back to Web API when not.

**Why hybrid?**
- iOS SDK requires Spotify app to be installed on device
- Some users may not have Spotify app installed
- Simulator testing requires Web API fallback
- Graceful degradation for edge cases

---

## Prerequisites

### 1. Spotify Dashboard Configuration

Make sure your app is registered at: https://developer.spotify.com/dashboard

**Required settings:**
- ✅ Bundle ID must match your Xcode project
- ✅ Redirect URI: `pacejam://callback` or `myapp://callback` (must match `SpotifyRemote.swift`)
- ✅ Add iOS SDK to "Native iOS apps" section

### 2. Info.plist Configuration

**Required entries:**
```xml
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>spotify</string>
</array>

<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLName</key>
        <string>com.yourcompany.pacejam</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>myapp</string>
        </array>
    </dict>
</array>
```

### 3. Verify SpotifyiOS Framework

Check that `SpotifyiOS.framework` is properly linked in your project:
- Xcode → Target → Frameworks, Libraries, and Embedded Content
- Should show `SpotifyiOS.framework` with "Embed & Sign"

---

## Key Differences: Web API vs iOS SDK

| Feature | Web API | iOS SDK |
|---------|---------|---------|
| Requires Spotify App | ❌ No | ✅ Yes (must be installed) |
| Works in Simulator | ✅ Yes | ⚠️ Limited (can test, but won't play) |
| Response Time | 200-500ms | <10ms |
| Rate Limits | ✅ Yes (strict) | ❌ No |
| Real-time Updates | ❌ No (must poll) | ✅ Yes (delegate callbacks) |
| Offline Support | ❌ No | ✅ Yes (if songs downloaded) |
| Track Metadata | Full details | Basic details |
| Audio Features | ✅ Can fetch | ❌ Must use Web API |

---

## Common Issues & Solutions

### Issue 1: "Failed to connect"
**Cause:** Redirect URI mismatch
**Fix:** Ensure `Info.plist` URL scheme matches `SpotifyRemote` configuration

### Issue 2: "No active device"
**Cause:** Spotify app not open or not playing
**Fix:** Start playback via Web API first, then switch to SDK control

### Issue 3: "Connection drops during workout"
**Cause:** Spotify app backgrounded or killed
**Fix:** Detect disconnection and attempt reconnection

### Issue 4: "Works on device but not simulator"
**Cause:** iOS Simulator can't run Spotify app
**Fix:** Use Web API fallback for simulator builds

---

## Testing Strategy

### 1. Unit Testing
- Test both Web API and SDK code paths
- Mock delegate callbacks
- Test connection/disconnection scenarios

### 2. Device Testing
- ✅ Test on real iPhone/iPad
- ✅ Test with Spotify app installed
- ✅ Test with Spotify app NOT installed (should fall back)
- ✅ Test playback during runs
- ✅ Test backgrounding/foregrounding

### 3. Edge Case Testing
- ⚠️ Spotify app killed during run
- ⚠️ Network loss during playback
- ⚠️ Access token expires mid-run
- ⚠️ Multiple active devices
- ⚠️ Premium vs Free account

---

## Benefits After Migration

### Performance
- **Before:** 200-500ms latency per action
- **After:** <10ms latency
- **Result:** Instant playback control

### Rate Limiting
- **Before:** Risk hitting API rate limits
- **After:** No rate limits on playback control
- **Result:** Reliable, unlimited playback actions

### User Experience
- **Before:** Delayed response to play/pause
- **After:** Instant response
- **Result:** Professional, native feel

### Real-time State
- **Before:** Must poll every X seconds
- **After:** Automatic push updates
- **Result:** Always in sync, no polling overhead

---

## Migration Checklist

### Pre-Migration
- [ ] Verify Spotify app installed on test device
- [ ] Check Spotify Dashboard configuration
- [ ] Verify `Info.plist` settings
- [ ] Backup current `SpotifyPlaybackManager.swift`

### During Migration
- [ ] Update `SpotifyAuthManager.finishLoginFlow()` to connect SDK
- [ ] Refactor `SpotifyPlaybackManager` to use SDK
- [ ] Add connection state monitoring
- [ ] Implement Web API fallback
- [ ] Update UI to show connection status

### Post-Migration Testing
- [ ] Test login flow (should auto-connect)
- [ ] Test play/pause controls
- [ ] Test next/previous track
- [ ] Test during actual run
- [ ] Test with app backgrounded
- [ ] Test reconnection after Spotify app restart

---

## Next Steps

I can help you implement this migration! Here's what I propose:

1. **Update SpotifyRemote.swift** - Add missing playback control methods
2. **Update SpotifyAuthManager.swift** - Connect SDK after login
3. **Refactor SpotifyPlaybackManager.swift** - Use SDK first, Web API fallback
4. **Add connection monitoring** - Handle disconnects gracefully
5. **Update ActiveRunView** - Show connection status

Would you like me to implement these changes? I'll create a hybrid system that:
- ✅ Uses iOS SDK when Spotify app is available (fast, reliable)
- ✅ Falls back to Web API when SDK unavailable (simulator, no app installed)
- ✅ Automatically reconnects if connection drops
- ✅ Shows connection status in debug builds

Let me know and I'll get started! 🚀
