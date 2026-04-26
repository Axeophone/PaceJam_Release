# 🔧 PaceJam Setup Guide

Welcome to PaceJam! This guide will help you configure the app with your own API credentials.

---

## 📋 Prerequisites

Before you can run PaceJam, you'll need to obtain API keys from:
1. **Spotify** (for music streaming and authentication)
2. **RapidAPI** (for track analysis features)

---

## 🎵 Step 1: Spotify API Setup

### 1.1 Create a Spotify Developer Account

1. Go to [Spotify Developer Dashboard](https://developer.spotify.com/dashboard)
2. Log in with your Spotify account (or create one if needed)
3. Accept the Terms of Service

### 1.2 Create a New App

1. Click **"Create an App"**
2. Fill in the following:
   - **App Name:** `PaceJam` (or any name you prefer)
   - **App Description:** `Running app with reactive music`
   - **Redirect URI:** `myapp://callback` (or your custom scheme - see below)
   - **Which API/SDKs are you planning to use?** Check "Web API"
3. Click **"Save"**

### 1.3 Get Your Client ID

1. On your app's dashboard, you'll see:
   - **Client ID** — Copy this value
2. Keep this page open, you'll need it in Step 3

### 1.4 Configure Redirect URI (Important!)

The redirect URI tells Spotify where to send users after they authorize your app.

**Default Configuration:**
- The app is pre-configured to use `myapp://callback`
- This works for testing, but you may want to customize it

**To Customize (Optional):**
1. Choose a unique URL scheme (e.g., `com.yourname.pacejam://callback`)
2. Update `SpotifyAuthConfig.swift` in the project:
   ```swift
   static let redirectURI = "com.yourname.pacejam://callback"
   static let callbackScheme = "com.yourname.pacejam"
   ```
3. Update the redirect URI in your Spotify Developer Dashboard
4. Update your app's URL scheme in Xcode:
   - Select your project → Info tab → URL Types
   - Set the URL scheme to match (e.g., `com.yourname.pacejam`)

---

## 🚀 Step 2: RapidAPI Setup

PaceJam uses RapidAPI to fetch track analysis data (tempo, genre, etc.).

### 2.1 Create a RapidAPI Account

1. Go to [RapidAPI](https://rapidapi.com/)
2. Sign up for a free account
3. Verify your email address

### 2.2 Subscribe to Track Analysis API

1. Visit the [Track Analysis API](https://rapidapi.com/Glavier/api/track-analysis/) page
2. Click **"Subscribe to Test"**
3. Choose a pricing plan:
   - **Basic (Free):** 500 requests/month
   - **Pro:** Higher limits if needed
4. Click **"Subscribe"**

### 2.3 Get Your API Key

1. Once subscribed, go to the API page
2. In the **"Endpoints"** section, you'll see:
   - **`x-rapidapi-key`** in the code snippets
3. Copy this API key (it looks like: `a1b2c3d4e5...`)

---

## 🔐 Step 3: Configure Your Secrets

### 3.1 Create Secrets.swift

1. In the project navigator, locate `Secrets.example.swift`
2. **Right-click** on the file and select **"Duplicate"**
3. Rename the duplicate to **`Secrets.swift`**
4. Open `Secrets.swift` and replace the placeholders:

```swift
import Foundation

enum Secrets {
    // Paste your Spotify Client ID here
    static let spotifyClientID = "a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6"
    
    // Paste your RapidAPI Key here
    static let rapidAPIKey = "a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6q7r8s9t0"
}
```

5. **Save the file**

### 3.2 Verify .gitignore

⚠️ **IMPORTANT:** `Secrets.swift` should **NEVER** be committed to version control.

The `.gitignore` file already includes:
```
Secrets.swift
```

To verify it's working:
```bash
git status
```

You should **NOT** see `Secrets.swift` in the list of changes. If you do, **DO NOT COMMIT IT**.

---

## ✅ Step 4: Test Your Configuration

### 4.1 Build the Project

1. Open the project in Xcode
2. Select a simulator or device
3. Press **⌘R** to build and run
4. The app should compile without errors

### 4.2 Test Spotify Login

1. Launch the app
2. Tap **"Connect with Spotify"**
3. You should be redirected to Spotify's login page
4. Log in with your Spotify account
5. You'll be asked to authorize PaceJam
6. After authorizing, you should be redirected back to the app

### 4.3 Test Track Analysis

1. Start playing a song in the app
2. The app should fetch tempo and genre data
3. Check the console for messages like:
   ```
   📊 Cached new data for [track-id]: tempo=120.0
   ```

---

## 🐛 Troubleshooting

### "No module named 'Secrets'"

**Problem:** You haven't created `Secrets.swift` yet.

**Solution:** Follow Step 3.1 to create the file from `Secrets.example.swift`.

---

### Spotify Login Fails

**Problem:** Redirect URI mismatch or Client ID is incorrect.

**Solutions:**
1. Verify your Client ID in `Secrets.swift` matches the Spotify Dashboard
2. Verify redirect URI in `SpotifyAuthConfig.swift` matches the Spotify Dashboard exactly
3. Check Xcode console for error messages
4. Make sure you added the redirect URI to your Spotify app settings

---

### Track Analysis Fails

**Problem:** RapidAPI key is invalid or you've exceeded your quota.

**Solutions:**
1. Verify your RapidAPI key in `Secrets.swift` is correct
2. Check your RapidAPI dashboard for:
   - Subscription status
   - Remaining API calls
   - Any billing issues
3. Check Xcode console for HTTP error codes:
   - `401` = Invalid API key
   - `429` = Rate limit exceeded
   - `403` = Subscription required

---

### "Session start result: false"

**Problem:** URL scheme is not properly configured.

**Solution:**
1. Open your project in Xcode
2. Select your target → **Info** tab
3. Expand **URL Types**
4. Make sure there's an entry with:
   - **Identifier:** `com.spotify.auth`
   - **URL Schemes:** `myapp` (or your custom scheme)

---

## 🔒 Security Best Practices

### ✅ DO:
- Keep your API keys in `Secrets.swift`
- Add `Secrets.swift` to `.gitignore`
- Rotate your RapidAPI key if it's accidentally exposed
- Use environment variables for CI/CD pipelines

### ❌ DON'T:
- Commit `Secrets.swift` to Git
- Share your API keys publicly
- Hardcode API keys directly in source files
- Post screenshots containing your keys

---

## 📚 Additional Resources

- [Spotify Web API Documentation](https://developer.spotify.com/documentation/web-api/)
- [Spotify iOS SDK Guide](https://developer.spotify.com/documentation/ios/)
- [RapidAPI Documentation](https://docs.rapidapi.com/)
- [Apple URL Scheme Documentation](https://developer.apple.com/documentation/xcode/defining-a-custom-url-scheme-for-your-app)

---

## 🆘 Need Help?

If you're still having issues:

1. Check the Xcode console for detailed error messages
2. Review the Spotify Developer Dashboard for any configuration issues
3. Verify your RapidAPI subscription is active
4. Open an issue on GitHub with:
   - Steps to reproduce
   - Console output (with API keys redacted)
   - Your Xcode/iOS version

---

## 🎉 You're Ready!

Once you've completed these steps, PaceJam should be fully functional. Happy running! 🏃‍♂️🎵
