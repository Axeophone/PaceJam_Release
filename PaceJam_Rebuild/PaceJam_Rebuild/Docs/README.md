# 🏃‍♂️ PaceJam

**PaceJam** is an iOS running app that syncs music playback to your running pace in real-time, creating an immersive and motivating workout experience.

---

## ✨ Features

- 🎵 **Reactive Music Playback**: Music speed adjusts to match your running pace
- 📊 **Real-time Pace Tracking**: Monitor your current pace, distance, and duration
- 🎧 **Spotify Integration**: Stream music directly from your Spotify library
- 💾 **Run History**: Track and review all your past runs
- 📈 **Workout Analytics**: View detailed statistics for each run
- 🗂️ **Playlist Management**: Access and play your Spotify playlists
- 🎼 **Track Analysis**: Get tempo and genre information for songs

---

## 🚀 Getting Started

### Prerequisites

- Xcode 15.0 or later
- iOS 17.0 or later
- A Spotify Premium account (required for playback)
- API credentials (see Setup)

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/pacejam.git
   cd pacejam
   ```

2. **Configure API Keys:**
   
   Follow the detailed instructions in **[SETUP.md](SETUP.md)** to:
   - Obtain a Spotify Client ID
   - Get a RapidAPI key
   - Configure your `Secrets.swift` file

3. **Open the project:**
   ```bash
   open PaceJam.xcodeproj
   ```

4. **Build and run:**
   - Select your target device or simulator
   - Press `⌘R` to build and run

---

## 🔐 Configuration

This app requires API keys from Spotify and RapidAPI.

### Quick Setup

1. **Create `Secrets.swift`** from the example:
   ```bash
   cp Secrets.example.swift Secrets.swift
   ```

2. **Fill in your API keys** in `Secrets.swift`:
   ```swift
   enum Secrets {
       static let spotifyClientID = "your_client_id_here"
       static let rapidAPIKey = "your_rapidapi_key_here"
   }
   ```

3. **Never commit `Secrets.swift`** (it's already in `.gitignore`)

For detailed setup instructions, see **[SETUP.md](SETUP.md)**.

---

## 📱 How It Works

### 1. Authentication
- Sign in with your Spotify account
- Grant permissions for playback and library access

### 2. Start a Run
- Choose a playlist or let the app select music
- Start running and music begins playing

### 3. Reactive Playback
- As you run faster, music tempo increases
- As you slow down, music tempo decreases
- Creates a natural feedback loop to maintain pace

### 4. Track Your Progress
- View real-time stats during your run
- Review detailed analytics after each workout
- Build a comprehensive run history

---

## 🛠️ Technology Stack

- **Language**: Swift
- **UI Framework**: SwiftUI
- **Database**: SQLite (custom DatabaseManager)
- **APIs**:
  - Spotify Web API (authentication, playback, library)
  - RapidAPI Track Analysis (tempo, genre detection)
- **Location Services**: Core Location
- **Health Integration**: HealthKit

---

## 📂 Project Structure

```
PaceJam/
├── Managers/
│   ├── SpotifyAuthManager.swift       # Spotify OAuth flow
│   ├── SpotifyPlaybackManager.swift   # Music playback control
│   ├── TrackAnalysisManager.swift     # Tempo/genre analysis
│   ├── DatabaseManager.swift          # SQLite database interface
│   ├── SessionManager.swift           # User session handling
│   └── WorkoutManager.swift           # Run tracking logic
├── Views/
│   ├── RunView.swift                  # Active run interface
│   ├── PostRunView.swift              # Post-run summary
│   ├── ActivityView.swift             # Run history
│   └── ProfileView.swift              # User profile
├── Models/
│   ├── SpotifyModels.swift           # Spotify data models
│   ├── Run.swift                      # Run data model
│   └── User.swift                     # User data model
└── Config/
    ├── SpotifyAuthConfig.swift        # Spotify configuration
    └── Secrets.example.swift          # API key template
```

---

## 🔒 Security & Privacy

### API Key Security
- ✅ API keys are stored in `Secrets.swift` (not committed)
- ✅ `.gitignore` prevents accidental commits
- ✅ Example template provided for setup

### User Data
- All user data is stored locally in SQLite
- Spotify tokens are stored in UserDefaults
- No user data is sent to external servers (except Spotify/RapidAPI)

### Recommendations
- For production apps, migrate tokens to **Keychain** for enhanced security
- Rotate API keys regularly
- Never share your `Secrets.swift` file

---

## 🤝 Contributing

Contributions are welcome! Please follow these guidelines:

1. **Fork the repository**
2. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```
3. **Commit your changes**
   ```bash
   git commit -m "Add your feature"
   ```
4. **Push to your branch**
   ```bash
   git push origin feature/your-feature-name
   ```
5. **Open a Pull Request**

### Security Note for Contributors
⚠️ **NEVER commit your `Secrets.swift` file.** Always verify with `git status` before committing.

---

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🐛 Known Issues & Limitations

- Requires Spotify Premium for playback
- RapidAPI free tier has limited requests (500/month)
- Tempo adjustment requires tracks with detectable BPM
- iOS 17.0+ required for latest SwiftUI features

---

## 🙏 Acknowledgments

- **Spotify** for their comprehensive Web API
- **RapidAPI** for track analysis services
- All contributors who help improve PaceJam

---

## 📧 Contact & Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/pacejam/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/pacejam/discussions)

---

## 🎯 Roadmap

Future features under consideration:
- [ ] Apple Music integration
- [ ] Social features (share runs, compete with friends)
- [ ] Custom pace zones and targets
- [ ] Audio coaching during runs
- [ ] Watch app for Apple Watch
- [ ] Advanced analytics and insights

---

**Happy Running! 🏃‍♂️🎵**
