# Remaining Issues to Fix

## 1. SpotifyPlaylistItem Definition ⚠️

**Issue:** `SpotifyPlaylistItem` is referenced but not defined in the codebase.

**Where it's used:**
- `RunSetupState.swift` line 29: `@Published var selectedPlaylist: SpotifyPlaylistItem? = nil`
- `ReactiveMusicCoordinator.swift` line 117: Accessing `playlist.name` and `playlist.id`
- `DatabaseManager.swift` line 934: `func cachePlaylists(_ items: [SpotifyPlaylistItem]...)`

**Solution:** You need to define this struct. Based on usage, it should look like:

```swift
// Create this file: SpotifyPlaylistItem.swift

import Foundation

struct SpotifyPlaylistItem: Codable, Identifiable {
    let id: String          // Spotify playlist ID
    let name: String        // Playlist name
    let description: String?
    let owner: Owner
    let tracks: Tracks
    let uri: String         // e.g., "spotify:playlist:37i9dQZF1DXcBWIGoYBM5M"
    
    struct Owner: Codable {
        let display_name: String?
        let id: String
    }
    
    struct Tracks: Codable {
        let total: Int
        let href: String
    }
}
```

**Or if you're constructing it from Playlist model:**
```swift
extension SpotifyPlaylistItem {
    init(from playlist: Playlist) {
        self.id = playlist.spotifyPlaylistID
        self.name = playlist.playlistName
        self.description = playlist.description
        self.uri = "spotify:playlist:\(playlist.spotifyPlaylistID)"
        // ... etc
    }
}
```

## 2. Missing Model Files

These are referenced but not shown in the codebase:

### User Model
**Referenced in:** `DatabaseManager.swift`, `SessionManager`
```swift
struct User {
    let userID: Int
    let firstName: String
    let lastName: String
    let phoneNumber: String?
    let email: String?
    let heightFeet: Int?
    let heightInches: Int?
    let spotifyAccountID: Int?
}
```

### Workout Model
**Referenced in:** `DatabaseManager.swift`, `WorkoutManager.swift`
```swift
struct Workout {
    let workoutID: Int?
    let totalTime: String
    let distance: String
    let paceAvg: String
    let date: String
    let timeOfStart: String
    let lapcount: String
    let userID: Int
    
    // Helper computed properties
    var distanceDouble: Double? {
        Double(distance)
    }
    
    static func from(totalSeconds: Int, distanceMiles: Double, 
                    averagePace: String, numberOfSplits: Int, 
                    userID: Int) -> Workout {
        // Implementation to create from workout session
    }
}
```

### Split Model
**Referenced in:** `DatabaseManager.swift`, `WorkoutManager.swift`
```swift
struct Split {
    let splitID: Int?
    let cadence: String
    let splitDistance: String
    let splitTime: String
    
    static func from(cadence: Int, distanceMiles: Double, 
                    timeSeconds: Int) -> Split {
        // Implementation
    }
}
```

### Playlist Model
**Referenced in:** `DatabaseManager.swift`
```swift
struct Playlist {
    let playlistID: Int?
    let playlistName: String
    let playlistLength: String?
    let description: String?
    let hrefPlaylist: String?
    let spotifyPlaylistID: String
    let spotifyAccountID: Int
    
    static func from(_ item: SpotifyPlaylistItem, accountID: Int) -> Playlist {
        // Convert from API response to DB model
    }
}
```

### WorkoutTemplate Model
**Referenced in:** `RunSetupState.swift`, `ActiveRunView.swift`
```swift
struct WorkoutTemplate {
    let id: UUID
    let name: String
    let description: String
    let segments: [WorkoutSegment]
    
    var expandedSegments: [(segment: WorkoutSegment, startMile: Double)] {
        // Calculate cumulative distances for each segment
    }
}
```

### WorkoutSegment Model
**Referenced in:** `WorkoutTemplate`, `ActiveRunView.swift`
```swift
struct WorkoutSegment {
    let name: String
    let distanceMiles: Double
    let targetBPM: Int
    let intensity: WorkoutIntensity
}

enum WorkoutIntensity {
    case warmup
    case easy
    case moderate
    case tempo
    case hard
    case cooldown
    
    var color: Color {
        // Return colors for each intensity
    }
}
```

## 3. Missing Manager Classes

### WorkoutIntervalManager
**Referenced in:** `ActiveRunView.swift`
```swift
@MainActor
final class WorkoutIntervalManager: ObservableObject {
    static let shared = WorkoutIntervalManager()
    
    @Published var currentSegmentIndex: Int = 0
    @Published var currentSegment: WorkoutSegment?
    @Published var nextSegment: WorkoutSegment?
    @Published var distanceToNextSegment: Double = 0
    @Published var targetBPM: Int = 0
    @Published var targetBPMMin: Int = 0
    @Published var targetBPMMax: Int = 0
    
    func configure(with workout: WorkoutTemplate) {
        // Setup intervals
    }
    
    func reset() {
        // Clear state
    }
}
```

### SessionManager
**Referenced in:** `ActiveRunView.swift`
```swift
@MainActor
final class SessionManager: ObservableObject {
    static let shared = SessionManager()
    
    @Published var currentUser: User?
    
    func login(user: User) {
        // Set current user
    }
    
    func logout() {
        // Clear current user
    }
}
```

### TrackAnalysisManager
**Referenced in:** `UserLibraryCacheManager.swift`
```swift
@MainActor
final class TrackAnalysisManager: ObservableObject {
    static let shared = TrackAnalysisManager()
    
    @Published var tempo: Double?
    @Published var genre: String?
    
    func fetchTrackData(for trackID: String) async {
        // Fetch from RapidAPI or similar
    }
}
```

### TokenStore
**Referenced in:** `SpotifyPlaybackManager.swift`, `DatabaseManager.swift`
```swift
@MainActor
final class TokenStore: ObservableObject {
    static let shared = TokenStore()
    
    @Published var accessToken: String?
    @Published var refreshToken: String?
    @Published var expiresAt: Date?
    
    func saveTokens(access: String, refresh: String, expiresIn: Int) {
        // Save tokens
    }
    
    func isTokenValid() -> Bool {
        // Check expiration
    }
}
```

### SpotifyRemote
**Referenced in:** `SpotifyPlaybackManager.swift`
```swift
@MainActor
final class SpotifyRemote: ObservableObject {
    static let shared = SpotifyRemote()
    
    @Published var playerState: SPTAppRemotePlayerState?
    @Published var isConnected: Bool = false
    
    func play(completion: @escaping (Error?) -> Void) { }
    func pause(completion: @escaping (Error?) -> Void) { }
    func skipNext(completion: @escaping (Error?) -> Void) { }
    func skipPrevious(completion: @escaping (Error?) -> Void) { }
    func playTrack(uri: String, completion: @escaping (Error?) -> Void) { }
    func refreshPlayerState(completion: @escaping (SPTAppRemotePlayerState?, Error?) -> Void) { }
}
```

## Quick Fix Priority

1. **HIGH**: Fix `SpotifyPlaylistItem` - needed for playlist playback to work
2. **HIGH**: Ensure all model files exist (User, Workout, Split, Playlist, etc.)
3. **MEDIUM**: Verify manager classes (WorkoutIntervalManager, SessionManager, etc.)
4. **LOW**: Fine-tune parameters (tempo tolerance, repeat avoidance count, etc.)

## Testing Checklist Once Fixed

- [ ] Personal Playlist mode starts playlist playback
- [ ] Tempo Chooses mode selects song matching initial pace
- [ ] Tempo Chooses mode switches songs when pace changes >5 BPM
- [ ] Genre mode filters songs by selected genre
- [ ] Target mode switches songs when intervals change
- [ ] No duplicate Song definitions causing conflicts
- [ ] All required model files are present
- [ ] All manager classes are implemented

