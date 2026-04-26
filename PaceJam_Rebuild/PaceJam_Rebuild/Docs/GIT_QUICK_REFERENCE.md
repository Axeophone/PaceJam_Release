# 🚀 Quick Git Commands for PaceJam

This is a quick reference for common git operations related to publishing PaceJam.

---

## 📝 Before Every Commit

```bash
# Check what files will be committed
git status

# Make sure Secrets.swift is NOT listed (should be ignored)
git status | grep Secrets.swift
# Should return nothing

# Preview your changes
git diff

# Preview staged changes
git diff --cached
```

---

## ✅ Initial Commit (First Time)

```bash
# Stage all the new files
git add README.md SETUP.md CONTRIBUTING.md LICENSE .gitignore
git add Secrets.example.swift PRE_PUBLISH_CHECKLIST.md
git add SpotifyAuthConfig.swift TrackAnalysisManager.swift

# Check status
git status

# Commit
git commit -m "Prepare for public release: secure API keys and add documentation"

# Push to GitHub
git push origin main
```

---

## 🔍 Verify Secrets are Ignored

```bash
# This should show Secrets.swift as ignored
git status --ignored

# This should NOT show Secrets.swift
git status
```

---

## 🧹 If You Accidentally Stage Secrets.swift

```bash
# Unstage the file
git reset HEAD Secrets.swift

# Verify it's unstaged
git status
```

---

## 🔐 Search for Exposed Secrets in History

```bash
# Find all occurrences of old API keys in git history
git log --all -S "YOUR_OLD_SPOTIFY_CLIENT_ID"

# Find all occurrences of the old RapidAPI key
git log --all -S "YOUR_OLD_RAPIDAPI_KEY"

# Search for any 32+ character hex strings (potential API keys)
git log --all -p | grep -E "[0-9a-f]{32,}"
```

---

## 🆕 Starting Fresh (Recommended)

If you want a completely clean history without any secrets:

```bash
# Backup your current repo
cp -r /path/to/pacejam /path/to/pacejam_backup

# Remove git history
cd /path/to/pacejam
rm -rf .git

# Initialize new repo
git init

# Add all files (Secrets.swift will be ignored by .gitignore)
git add .

# Create initial commit
git commit -m "Initial public release of PaceJam

PaceJam is an iOS running app with reactive music playback.

Features:
- Spotify integration for music streaming
- Real-time pace tracking with tempo adjustment
- Run history and analytics
- Playlist management

See SETUP.md for configuration instructions."

# Add remote
git remote add origin https://github.com/yourusername/pacejam.git

# Push to new repo
git push -u origin main
```

---

## 📦 Common Workflows

### Adding New Files
```bash
git add <filename>
git commit -m "Add <description>"
git push
```

### Updating README
```bash
git add README.md
git commit -m "Update README: <what changed>"
git push
```

### Fixing a Bug
```bash
git checkout -b fix/bug-description
# Make changes
git add <changed-files>
git commit -m "Fix: <description of fix>"
git push origin fix/bug-description
# Create pull request on GitHub
```

---

## 🔖 Creating a Release

```bash
# Tag the current commit
git tag -a v1.0.0 -m "Version 1.0.0 - Initial public release"

# Push tags to remote
git push origin --tags

# On GitHub: Create a release from this tag
```

---

## 🆘 Emergency: Secrets Were Pushed

If you accidentally pushed `Secrets.swift`:

```bash
# 1. Immediately remove from staging
git rm --cached Secrets.swift

# 2. Commit the removal
git commit -m "Remove accidentally committed secrets"

# 3. Force push (if no one else has pulled)
git push --force

# 4. ROTATE YOUR API KEYS IMMEDIATELY
# - RapidAPI: https://rapidapi.com/developer/security
# - Spotify: https://developer.spotify.com/dashboard

# 5. If others have already pulled, history is compromised
# - You'll need to force push to rewrite history
# - OR start a fresh repo (see "Starting Fresh" above)
```

---

## 📋 Useful Git Commands

### View Commit History
```bash
# Simple log
git log

# Prettier log
git log --oneline --graph --decorate

# Show changes in last commit
git show
```

### Undo Changes
```bash
# Undo unstaged changes to a file
git checkout -- <filename>

# Undo all unstaged changes
git checkout -- .

# Undo last commit (keep changes)
git reset --soft HEAD~1

# Undo last commit (discard changes - DANGEROUS)
git reset --hard HEAD~1
```

### Branches
```bash
# Create and switch to new branch
git checkout -b feature/new-feature

# Switch to existing branch
git checkout main

# List all branches
git branch -a

# Delete local branch
git branch -d feature/old-feature
```

---

## 🎯 Pre-Push Checklist

Before `git push`, always check:

```bash
# 1. Status check
git status

# 2. Verify no secrets
git status | grep -i secret
# Should only show Secrets.example.swift

# 3. Review changes
git diff --cached

# 4. Verify .gitignore is working
git status --ignored | grep Secrets.swift
# Should show: Secrets.swift (under ignored files)

# 5. Safe to push!
git push
```

---

## 💡 Tips

1. **Commit Often**: Small, focused commits are better than large ones
2. **Descriptive Messages**: Future you will thank present you
3. **Pull Before Push**: `git pull` before `git push` to avoid conflicts
4. **Branch for Features**: Don't commit directly to `main` for big changes
5. **Review Before Commit**: Always run `git diff` before committing

---

## 🔗 Resources

- [Git Official Documentation](https://git-scm.com/doc)
- [GitHub Guides](https://guides.github.com/)
- [Oh Shit, Git!?!](https://ohshitgit.com/) - For when things go wrong

---

**Remember: Once you push to a public repo, assume all committed data is permanent and public forever. Always double-check before pushing!**
