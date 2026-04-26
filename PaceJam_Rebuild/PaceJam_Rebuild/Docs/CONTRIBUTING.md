# Contributing to PaceJam

Thank you for your interest in contributing to PaceJam! We welcome contributions from the community.

---

## 🔐 Security First

Before making any commits, please ensure:

### ✅ Never Commit Secrets

- **NEVER** commit your `Secrets.swift` file
- **NEVER** hardcode API keys, tokens, or credentials
- **ALWAYS** verify with `git status` before committing

### Check Before Committing

Run these checks before every commit:

```bash
# Verify Secrets.swift is not staged
git status | grep "Secrets.swift"
# Should return nothing or "Untracked"

# Search for potential exposed keys (should return no matches in your changes)
git diff --cached | grep -i "client.*id.*="
git diff --cached | grep -i "api.*key.*="
```

---

## 🤝 How to Contribute

### 1. Fork & Clone

```bash
git clone https://github.com/yourusername/pacejam.git
cd pacejam
```

### 2. Set Up Your Environment

Follow **[SETUP.md](SETUP.md)** to configure your API keys.

### 3. Create a Branch

```bash
git checkout -b feature/your-feature-name
```

Use descriptive branch names:
- `feature/add-apple-music-support`
- `fix/playback-crash-on-pause`
- `docs/update-setup-instructions`

### 4. Make Your Changes

- Write clean, documented code
- Follow existing code style and conventions
- Add comments for complex logic
- Update documentation if needed

### 5. Test Thoroughly

- Build and run the app
- Test your changes on a real device if possible
- Verify no new warnings or errors
- Test edge cases

### 6. Commit

Use clear, descriptive commit messages:

```bash
git commit -m "Add tempo adjustment range configuration"
```

**Good commit messages:**
- ✅ "Fix crash when Spotify session expires"
- ✅ "Add support for custom pace targets"
- ✅ "Improve run history loading performance"

**Bad commit messages:**
- ❌ "Fix bug"
- ❌ "Update code"
- ❌ "Changes"

### 7. Push & Create Pull Request

```bash
git push origin feature/your-feature-name
```

Then open a Pull Request on GitHub with:
- Clear description of changes
- Why the change is needed
- Any testing performed
- Screenshots (if UI changes)

---

## 📋 Pull Request Checklist

Before submitting your PR, ensure:

- [ ] Code builds without errors or warnings
- [ ] No `Secrets.swift` or API keys committed
- [ ] Code follows existing style conventions
- [ ] Added comments for complex logic
- [ ] Updated documentation (if needed)
- [ ] Tested on device/simulator
- [ ] No print statements with sensitive data (tokens, keys, emails)
- [ ] No hardcoded test data or credentials

---

## 💻 Code Style Guidelines

### Swift Conventions

- Use `camelCase` for variables and functions
- Use `PascalCase` for types and protocols
- Prefer `let` over `var` when possible
- Use meaningful variable names
- Add `// MARK:` comments to organize code sections

### SwiftUI Best Practices

- Keep views small and composable
- Extract complex logic to separate functions
- Use `@State` for view-local state
- Use `@Published` in ObservableObject classes
- Prefer async/await over callbacks

### Comments

```swift
// ✅ Good: Explains WHY
// Apply a 30-second buffer to prevent token refresh race conditions
let expiryDate = Date().addingTimeInterval(TimeInterval(expires_in - 30))

// ❌ Bad: Explains WHAT (code is self-evident)
// Set the expiry date
let expiryDate = Date().addingTimeInterval(30)
```

### Print Statements

- Use emoji for visual categorization: `✅ ❌ 🔄 📊 🎵`
- Include context in messages
- **NEVER** print tokens, API keys, or sensitive data

```swift
// ✅ Good
print("✅ Successfully cached playlist with \(tracks.count) tracks")

// ❌ Bad - exposes token
print("Token: \(accessToken)")

// ❌ Bad - not helpful
print("Done")
```

---

## 🐛 Reporting Bugs

### Before Reporting

1. Check if the issue already exists
2. Verify you're using the latest version
3. Test with a fresh install (if possible)

### Bug Report Template

```markdown
**Describe the bug**
A clear description of what the bug is.

**To Reproduce**
Steps to reproduce the behavior:
1. Go to '...'
2. Tap on '...'
3. See error

**Expected behavior**
What you expected to happen.

**Screenshots**
If applicable, add screenshots.

**Environment:**
 - Device: [e.g. iPhone 15 Pro]
 - iOS Version: [e.g. 17.4]
 - App Version: [e.g. 1.0.0]

**Additional context**
Any other relevant information.

**Console Output** (redact API keys!)
```
Paste relevant console output here
```
```

---

## 💡 Feature Requests

We welcome feature suggestions! Please:

1. Check if the feature has already been requested
2. Clearly describe the feature and use case
3. Explain why it would be valuable
4. Consider implementation complexity

---

## 🧪 Testing Guidelines

### Manual Testing

When adding new features, test:
- ✅ Happy path (expected usage)
- ✅ Edge cases (empty data, nil values, etc.)
- ✅ Error handling (network failures, invalid data)
- ✅ UI on different screen sizes
- ✅ Dark mode / Light mode
- ✅ Accessibility features

### Areas to Test

- **Spotify Integration**: Login, playback, library access
- **Run Tracking**: Start, pause, resume, finish runs
- **Database**: Save/load operations, migrations
- **UI**: Responsiveness, navigation, state updates

---

## 🎯 Priority Areas for Contribution

We especially welcome contributions in these areas:

### High Priority
- 🐛 Bug fixes and stability improvements
- 📝 Documentation improvements
- ♿ Accessibility enhancements
- 🧪 Test coverage

### Medium Priority
- ✨ New features (discuss in issues first)
- 🎨 UI/UX improvements
- ⚡ Performance optimizations

### Nice to Have
- 🌍 Internationalization
- 🎵 Apple Music support
- ⌚ Apple Watch app

---

## ❓ Questions?

- Check existing [Issues](https://github.com/yourusername/pacejam/issues)
- Start a [Discussion](https://github.com/yourusername/pacejam/discussions)
- Review the [SETUP.md](SETUP.md) guide

---

## 📜 Code of Conduct

### Our Standards

- ✅ Be respectful and inclusive
- ✅ Welcome newcomers and help them learn
- ✅ Give constructive feedback
- ✅ Focus on what's best for the project

### Unacceptable Behavior

- ❌ Harassment or discriminatory language
- ❌ Trolling or insulting comments
- ❌ Publishing others' private information
- ❌ Unprofessional conduct

---

## 🙏 Thank You!

Every contribution, no matter how small, helps make PaceJam better. We appreciate your time and effort!

---

**Ready to contribute? Start by checking out our [open issues](https://github.com/yourusername/pacejam/issues) or suggesting a new feature!**
