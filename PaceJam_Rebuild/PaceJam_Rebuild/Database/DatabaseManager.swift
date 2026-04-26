//
//  DatabaseManager.swift
//  PaceJam_Rebuild
//
//  Created by Ryan Alford on 2/9/26.
//

import Foundation
import FMDB

// NOTE: this class is instantiated in the .app file for this project. Its copy and open functions should run on launch.

class DatabaseManager {

    static let shared = DatabaseManager()
    
    //^^ this insures there is only one instance of this class in the app

    var database: FMDatabase?
    var databaseQueue: FMDatabaseQueue?
    
    //^^ This is the actual DB connection that we work with.
    //^^ databaseQueue is thread-safe for concurrent operations

    private init() {
        copyDatabaseIfNeeded()
        openDatabase()
        
    }
    
    
    // MARK: - DB Setup
    
    // this function finds and copies the database to the "documents" folder
    
    // DBs bundled within the app are read only, and won't be editable.
    
    private func copyDatabaseIfNeeded() {

        let fileManager = FileManager.default  //instantiates file manager class

        guard let bundleURL = Bundle.main.url(forResource: "PaceJam", withExtension: "db") else {
            print("❌ Database not found in bundle")
            return
            
            // ^^ This command searches the app bundle for PaceJam.DB
            
            // The below commands will search the documents directory for an existing DB, and copy it over if it does not exist already
        }

        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]

        let destinationURL = documentsURL.appendingPathComponent("PaceJam.db")

        if !fileManager.fileExists(atPath: destinationURL.path) {
            do {
                try fileManager.copyItem(at: bundleURL, to: destinationURL)
                print("✅ Database copied")
            } catch {
                print("❌ Copy error: \(error)")
            }
        }
    }
    
    // This function allows us to "open the database" - Letting us read and write to it.
    
    private func openDatabase() {

        let fileManager = FileManager.default
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dbURL = documentsURL.appendingPathComponent("PaceJam.db")

        database = FMDatabase(url: dbURL)

        if database?.open() == true {
            print("✅ Database opened")
        } else {
            print("❌ Could not open database")
        }
        
        // Also create a thread-safe database queue
        databaseQueue = FMDatabaseQueue(url: dbURL)
        if databaseQueue != nil {
            print("✅ Database queue created")
        } else {
            print("❌ Could not create database queue")
        }
    }
    
    // MARK: - User Session managment
    
    // Tries to find the active database user
    
    func getActiveUser() -> User? {
        // Use UserDefaults to track active user since schema doesn't have isActive column yet
        guard let activeUserID = UserDefaults.standard.value(forKey: "activeUserID") as? Int else {
            return nil
        }
        
        return getUser(activeUserID)
    }
    
    func getUser(_ userID: Int) -> User? {
        let sql = "SELECT * FROM users WHERE userID = ? LIMIT 1"

        do {
            if let rs = try database?.executeQuery(sql, values: [userID]), rs.next() {

                return User(
                    userID: Int(rs.int(forColumn: "userID")),
                    firstName: rs.string(forColumn: "userFirstName") ?? "",
                    lastName: rs.string(forColumn: "userLastName") ?? "",
                    phoneNumber: rs.string(forColumn: "phoneNumb"),
                    email: rs.string(forColumn: "userEmail"),
                    heightFeet: rs.columnIsNull("heightFeet") ? nil : Int(rs.int(forColumn: "heightFeet")),
                    heightInches: rs.columnIsNull("heightInches") ? nil : Int(rs.int(forColumn: "heightInches")),
                    spotifyAccountID: rs.columnIsNull("spotifyAccount__accountID") ? nil : Int(rs.int(forColumn: "spotifyAccount__accountID"))
                )
            }
        } catch {
            print("DB error getting user:", error)
        }

        return nil
    }


    func setActiveUser(_ id: Int) {
        // Use UserDefaults instead of isActive column
        UserDefaults.standard.set(id, forKey: "activeUserID")
        print("✅ Set active user ID: \(id)")
    }
    
    func clearActiveUser(_ id: Int) {
        // Clear from UserDefaults
        UserDefaults.standard.removeObject(forKey: "activeUserID")
        print("✅ Cleared active user")
    }
    // MARK: Spotify account handling
    
    // Save or update a Spotify account
    func saveSpotifyAccount(spotifyUserID: String, accessToken: String, refreshToken: String, expiresAt: Int) -> Int {
        // Check if account exists
        let checkSQL = "SELECT accountID FROM spotifyAccount WHERE spotifyUserID = ? LIMIT 1"
        do {
            if let rs = try database?.executeQuery(checkSQL, values: [spotifyUserID]), rs.next() {
                let id = Int(rs.int(forColumn: "accountID"))
                try database?.executeUpdate(
                    "UPDATE spotifyAccount SET accessToken = ?, refreshToken = ?, expiresAt = ? WHERE accountID = ?",
                    values: [accessToken, refreshToken, expiresAt, id]
                )
                print("✅ Updated Spotify account ID: \(id)")
                return id
            } else {
                try database?.executeUpdate(
                    "INSERT INTO spotifyAccount (spotifyUserID, accessToken, refreshToken, expiresAt) VALUES (?, ?, ?, ?)",
                    values: [spotifyUserID, accessToken, refreshToken, expiresAt]
                )
                let id = Int(database!.lastInsertRowId)
                print("✅ Created Spotify account ID: \(id)")
                return id
            }
        } catch {
            print("❌ DB error saving Spotify account:", error)
            return -1
        }
    }

    // Create or update a user
    func createOrUpdateUser(firstName: String, lastName: String, spotifyAccountID: Int?) -> Int {
        // Check if user with this Spotify account already exists
        if let spotifyAccountID = spotifyAccountID {
            let checkSQL = "SELECT userID FROM users WHERE spotifyAccount__accountID = ? LIMIT 1"
            do {
                if let rs = try database?.executeQuery(checkSQL, values: [spotifyAccountID]), rs.next() {
                    let existingUserID = Int(rs.int(forColumn: "userID"))
                    print("✅ Found existing user ID: \(existingUserID)")
                    return existingUserID
                }
            } catch {
                print("❌ DB error checking for existing user:", error)
            }
        }
        
        // Create new user if not found
        do {
            try database?.executeUpdate(
                "INSERT INTO users (userFirstName, userLastName, spotifyAccount__accountID) VALUES (?, ?, ?)",
                values: [firstName, lastName, spotifyAccountID as Any]
            )
            let newUserID = Int(database!.lastInsertRowId)
            print("✅ Created new user ID: \(newUserID)")
            return newUserID
        } catch {
            print("❌ DB error creating user:", error)
            return -1
        }
    }

    
    
    
    // MARK: - CRUD Operations
    
    // MARK: - Spotify Account CRUD
    
    
    
    
    
    // MARK: - Songs CRUD

    // Insert a new song into the songs table
    func insertSong(_ song: Song) -> Int? {
        guard let db = database else { return nil }

        do {
            try db.executeUpdate(
                """
                INSERT INTO songs
                (spotifyURL, spotifySongID, title, genre, artist, album, bpm, spotifyAccount_accountID)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                values: [
                    song.spotifyURL,
                    song.spotifySongID,
                    song.title,
                    song.genre ?? "",
                    song.artist,
                    song.album ?? "",
                    song.bpm ?? "",
                    song.spotifyAccountID
                ]
            )
            return Int(db.lastInsertRowId)
        } catch {
            print("DB error inserting song:", error)
            return nil
        }
    }

    // Update the BPM of an existing song
    func updateBPM(forSongID songID: Int, bpm: String) {
        guard let db = database else { return }

        do {
            try db.executeUpdate(
                "UPDATE songs SET bpm = ? WHERE songID = ?",
                values: [bpm, songID]
            )
        } catch {
            print("DB error updating BPM:", error)
        }
    }

    // Get all songs for a given Spotify account
    func getAllSongs(forAccountID accountID: Int) -> [Song] {
        guard let db = database else { return [] }
        var songs: [Song] = []

        let sql = "SELECT * FROM songs WHERE spotifyAccount_accountID = ?"

        do {
            let rs = try db.executeQuery(sql, values: [accountID])
            while rs.next() {
                let song = Song(
                    songID: Int(rs.int(forColumn: "songID")),
                    spotifyURL: rs.string(forColumn: "spotifyURL") ?? "",
                    spotifySongID: rs.string(forColumn: "spotifySongID") ?? "",
                    title: rs.string(forColumn: "title") ?? "",
                    genre: rs.string(forColumn: "genre"),
                    artist: rs.string(forColumn: "artist") ?? "",
                    album: rs.string(forColumn: "album"),
                    bpm: rs.string(forColumn: "bpm"),
                    spotifyAccountID: Int(rs.int(forColumn: "spotifyAccount_accountID"))
                )
                songs.append(song)
            }
        } catch {
            print("DB error getting all songs:", error)
        }

        return songs
    }
    
    // Get songs filtered by tempo range (±tolerance BPM)
    func getSongsByTempo(forAccountID accountID: Int, targetBPM: Double, tolerance: Double = 5.0) -> [Song] {
        guard let db = database else { return [] }
        var songs: [Song] = []
        
        let minBPM = targetBPM - tolerance
        let maxBPM = targetBPM + tolerance
        
        // Query songs with BPM in range (convert TEXT to REAL for comparison)
        let sql = """
        SELECT * FROM songs 
        WHERE spotifyAccount_accountID = ? 
        AND bpm IS NOT NULL 
        AND CAST(bpm AS REAL) BETWEEN ? AND ?
        """
        
        do {
            let rs = try db.executeQuery(sql, values: [accountID, minBPM, maxBPM])
            while rs.next() {
                let song = Song(
                    songID: Int(rs.int(forColumn: "songID")),
                    spotifyURL: rs.string(forColumn: "spotifyURL") ?? "",
                    spotifySongID: rs.string(forColumn: "spotifySongID") ?? "",
                    title: rs.string(forColumn: "title") ?? "",
                    genre: rs.string(forColumn: "genre"),
                    artist: rs.string(forColumn: "artist") ?? "",
                    album: rs.string(forColumn: "album"),
                    bpm: rs.string(forColumn: "bpm"),
                    spotifyAccountID: Int(rs.int(forColumn: "spotifyAccount_accountID"))
                )
                songs.append(song)
            }
        } catch {
            print("DB error getting songs by tempo:", error)
        }
        
        return songs
    }
    
    // Get songs filtered by tempo range AND genre
    func getSongsByTempoAndGenre(forAccountID accountID: Int, targetBPM: Double, genre: String, tolerance: Double = 5.0) -> [Song] {
        guard let db = database else { return [] }
        var songs: [Song] = []
        
        let minBPM = targetBPM - tolerance
        let maxBPM = targetBPM + tolerance
        
        // Normalize genre for case-insensitive matching
        let normalizedGenre = genre.lowercased().replacingOccurrences(of: " ", with: "-")
        
        let sql = """
        SELECT * FROM songs 
        WHERE spotifyAccount_accountID = ? 
        AND bpm IS NOT NULL 
        AND CAST(bpm AS REAL) BETWEEN ? AND ?
        AND (LOWER(genre) LIKE ? OR LOWER(genre) LIKE ?)
        """
        
        do {
            let rs = try db.executeQuery(sql, values: [
                accountID, 
                minBPM, 
                maxBPM, 
                "%\(normalizedGenre)%",
                "%\(genre.lowercased())%"
            ])
            while rs.next() {
                let song = Song(
                    songID: Int(rs.int(forColumn: "songID")),
                    spotifyURL: rs.string(forColumn: "spotifyURL") ?? "",
                    spotifySongID: rs.string(forColumn: "spotifySongID") ?? "",
                    title: rs.string(forColumn: "title") ?? "",
                    genre: rs.string(forColumn: "genre"),
                    artist: rs.string(forColumn: "artist") ?? "",
                    album: rs.string(forColumn: "album"),
                    bpm: rs.string(forColumn: "bpm"),
                    spotifyAccountID: Int(rs.int(forColumn: "spotifyAccount_accountID"))
                )
                songs.append(song)
            }
        } catch {
            print("DB error getting songs by tempo and genre:", error)
        }
        
        return songs
    }
    
    // Get a single song by Spotify song ID
    func getSong(bySpotifyID spotifyID: String, forAccountID accountID: Int) -> Song? {
        guard let db = database else { return nil }
        
        let sql = """
        SELECT * FROM songs 
        WHERE spotifySongID = ? 
        AND spotifyAccount_accountID = ?
        LIMIT 1
        """
        
        do {
            let rs = try db.executeQuery(sql, values: [spotifyID, accountID])
            if rs.next() {
                return Song(
                    songID: Int(rs.int(forColumn: "songID")),
                    spotifyURL: rs.string(forColumn: "spotifyURL") ?? "",
                    spotifySongID: rs.string(forColumn: "spotifySongID") ?? "",
                    title: rs.string(forColumn: "title") ?? "",
                    genre: rs.string(forColumn: "genre"),
                    artist: rs.string(forColumn: "artist") ?? "",
                    album: rs.string(forColumn: "album"),
                    bpm: rs.string(forColumn: "bpm"),
                    spotifyAccountID: Int(rs.int(forColumn: "spotifyAccount_accountID"))
                )
            }
        } catch {
            print("DB error getting song by Spotify ID:", error)
        }
        
        return nil
    }
    
    // Update BPM and genre for a song (when fetched from RapidAPI)
    func updateSongAnalysis(spotifyID: String, bpm: Double?, genre: String?, forAccountID accountID: Int) {
        guard let queue = databaseQueue else {
            print("❌ Database queue not available")
            return
        }
        
        var updates: [String] = []
        var values: [Any] = []
        
        if let bpm = bpm {
            updates.append("bpm = ?")
            values.append(String(bpm))
        }
        
        if let genre = genre {
            updates.append("genre = ?")
            values.append(genre)
        }
        
        guard !updates.isEmpty else { return }
        
        values.append(spotifyID)
        values.append(accountID)
        
        let sql = """
        UPDATE songs 
        SET \(updates.joined(separator: ", "))
        WHERE spotifySongID = ? 
        AND spotifyAccount_accountID = ?
        """
        
        // Use thread-safe queue for update
        queue.inDatabase { db in
            do {
                try db.executeUpdate(sql, values: values)
            } catch {
                print("DB error updating song analysis:", error)
            }
        }
    }
    
    // Count songs with BPM data
    func getSongAnalysisStats(forAccountID accountID: Int) -> (total: Int, analyzed: Int) {
        guard let db = database else { return (0, 0) }
        
        var total = 0
        var analyzed = 0
        
        do {
            // Get total count (🔧 Fixed column name)
            let totalSQL = "SELECT COUNT(*) as count FROM songs WHERE spotifyAccount_accountID = ?"
            let totalRS = try db.executeQuery(totalSQL, values: [accountID])
            if totalRS.next() {
                total = Int(totalRS.int(forColumn: "count"))
            }
            
            // Get analyzed count (songs with BPM) (🔧 Fixed column name)
            let analyzedSQL = """
            SELECT COUNT(*) as count FROM songs 
            WHERE spotifyAccount_accountID = ? 
            AND bpm IS NOT NULL 
            AND bpm != ''
            """
            let analyzedRS = try db.executeQuery(analyzedSQL, values: [accountID])
            if analyzedRS.next() {
                analyzed = Int(analyzedRS.int(forColumn: "count"))
            }
        } catch {
            print("DB error getting analysis stats:", error)
        }
        
        return (total, analyzed)
    }
    
    
    /// Fetches the full Spotify library for the given Spotify account ID
    /// and caches it locally in the songs table, avoiding duplicates.
    func cacheSpotifyLibrary(forSpotifyAccountID accountID: Int) async {

        // 1️⃣ Ensure you have a valid access token
        guard let spotifyAccessToken = TokenStore.shared.accessToken else {
            print("No Spotify access token available")
            return
        }

        // 2️⃣ Fetch existing song IDs once for performance
        let existingSongIDs = Set(getAllSongs(forAccountID: accountID).map { $0.spotifySongID })
        var newSongsCount = 0
        var nextURL: URL? = URL(string: "https://api.spotify.com/v1/me/tracks?limit=50")

        // 3️⃣ Loop through pages of Spotify library
        while let url = nextURL {
            var request = URLRequest(url: url)
            request.setValue("Bearer \(spotifyAccessToken)", forHTTPHeaderField: "Authorization")

            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let httpResp = response as? HTTPURLResponse, httpResp.statusCode == 200 else {
                    print("Spotify library fetch failed")
                    break
                }

                // Decode response
                let libraryResponse = try JSONDecoder().decode(SpotifyLibraryResponse.self, from: data)

                // 4️⃣ Batch insert songs using thread-safe database queue
                guard let queue = databaseQueue else {
                    print("❌ Database queue not available")
                    return
                }
                
                // Collect songs to insert for this page
                var songsToInsert: [Song] = []
                
                for item in libraryResponse.items {
                    let track = item.track

                    // Skip duplicate song IDs
                    if existingSongIDs.contains(track.id) {
                        continue
                    }

                    // Map Spotify track to Song struct
                    let song = Song(
                        songID: nil,
                        spotifyURL: track.external_urls.spotify,
                        spotifySongID: track.id,
                        title: track.name,
                        genre: nil, // Optional: can fill later
                        artist: track.artists.map { $0.name }.joined(separator: ", "),
                        album: track.album.name,
                        bpm: nil, // Optional: fill later from RapidAPI
                        spotifyAccountID: accountID
                    )
                    
                    songsToInsert.append(song)
                }

                // Batch insert all songs from this page in a transaction
                queue.inTransaction { db, rollback in
                    for song in songsToInsert {
                        do {
                            try db.executeUpdate(
                                """
                                INSERT INTO songs
                                (spotifyURL, spotifySongID, title, genre, artist, album, bpm, spotifyAccount_accountID)
                                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                                """,
                                values: [
                                    song.spotifyURL,
                                    song.spotifySongID,
                                    song.title,
                                    song.genre ?? "",
                                    song.artist,
                                    song.album ?? "",
                                    song.bpm ?? "",
                                    song.spotifyAccountID
                                ]
                            )
                            newSongsCount += 1
                        } catch {
                            print("❌ Error inserting song: \(error)")
                            // Don't rollback for individual song failures
                        }
                    }
                }

                // Prepare next page
                if let next = libraryResponse.next, let nextSpotifyURL = URL(string: next) {
                    nextURL = nextSpotifyURL
                } else {
                    nextURL = nil
                }

            } catch {
                print("Error fetching Spotify library:", error)
                break
            }
        }

        print("✅ Cached \(newSongsCount) new songs for accountID \(accountID)")
    }
    
    
    // MARK: - Workouts CRUD
    
    /// Save a completed workout to the database
    func saveWorkout(_ workout: Workout) -> Int? {
        guard let db = database else { return nil }
        
        do {
            try db.executeUpdate(
                """
                INSERT INTO workouts (totalTime, distance, paceAvg, date, timeOfStart, lapcount, users_userID)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                values: [
                    workout.totalTime,
                    workout.distance,
                    workout.paceAvg,
                    workout.date,
                    workout.timeOfStart,
                    workout.lapcount,
                    workout.userID
                ]
            )
            let workoutID = Int(db.lastInsertRowId)
            print("✅ Workout saved with ID: \(workoutID)")
            return workoutID
        } catch {
            print("❌ Error saving workout: \(error)")
            return nil
        }
    }
    
    /// Get all workouts for a specific user
    func getWorkouts(forUserID userID: Int, limit: Int? = nil) -> [Workout] {
        guard let db = database else { return [] }
        var workouts: [Workout] = []
        
        var sql = "SELECT * FROM workouts WHERE users_userID = ? ORDER BY date DESC"
        if let limit = limit {
            sql += " LIMIT \(limit)"
        }
        
        do {
            let rs = try db.executeQuery(sql, values: [userID])
            while rs.next() {
                let workout = Workout(
                    workoutID: Int(rs.int(forColumn: "workoutID")),
                    totalTime: rs.string(forColumn: "totalTime") ?? "",
                    distance: rs.string(forColumn: "distance") ?? "",
                    paceAvg: rs.string(forColumn: "paceAvg") ?? "",
                    date: rs.string(forColumn: "date") ?? "",
                    timeOfStart: rs.string(forColumn: "timeOfStart") ?? "",
                    lapcount: rs.string(forColumn: "lapcount") ?? "",
                    userID: Int(rs.int(forColumn: "users_userID"))
                )
                workouts.append(workout)
            }
        } catch {
            print("❌ Error fetching workouts: \(error)")
        }
        
        return workouts
    }
    
    /// Get workouts from the last 7 days for a specific user
    func getWeeklyWorkouts(forUserID userID: Int) -> [Workout] {
        guard let db = database else { return [] }
        var workouts: [Workout] = []
        
        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        let dateFormatter = ISO8601DateFormatter()
        let cutoffDate = dateFormatter.string(from: sevenDaysAgo)
        
        let sql = "SELECT * FROM workouts WHERE users_userID = ? AND date >= ? ORDER BY date DESC"
        
        do {
            let rs = try db.executeQuery(sql, values: [userID, cutoffDate])
            while rs.next() {
                let workout = Workout(
                    workoutID: Int(rs.int(forColumn: "workoutID")),
                    totalTime: rs.string(forColumn: "totalTime") ?? "",
                    distance: rs.string(forColumn: "distance") ?? "",
                    paceAvg: rs.string(forColumn: "paceAvg") ?? "",
                    date: rs.string(forColumn: "date") ?? "",
                    timeOfStart: rs.string(forColumn: "timeOfStart") ?? "",
                    lapcount: rs.string(forColumn: "lapcount") ?? "",
                    userID: Int(rs.int(forColumn: "users_userID"))
                )
                workouts.append(workout)
            }
        } catch {
            print("❌ Error fetching weekly workouts: \(error)")
        }
        
        return workouts
    }
    
    /// Calculate weekly statistics (miles and number of runs)
    func getWeeklyStats(forUserID userID: Int) -> (miles: Double, runs: Int) {
        let workouts = getWeeklyWorkouts(forUserID: userID)
        
        let totalMiles = workouts.compactMap { $0.distanceDouble }.reduce(0, +)
        let totalRuns = workouts.count
        
        return (totalMiles, totalRuns)
    }
    
    /// Calculate current workout streak (consecutive days with runs)
    func getCurrentStreak(forUserID userID: Int) -> Int {
        let workouts = getWorkouts(forUserID: userID)
        guard !workouts.isEmpty else { return 0 }
        
        let dateFormatter = ISO8601DateFormatter()
        let calendar = Calendar.current
        var streak = 0
        var checkDate = calendar.startOfDay(for: Date())
        
        // Get unique workout dates (only count one run per day)
        let workoutDates = Set(workouts.compactMap { workout -> Date? in
            guard let date = dateFormatter.date(from: workout.date) else { return nil }
            return calendar.startOfDay(for: date)
        }).sorted(by: >)
        
        // Count consecutive days backwards from today
        for workoutDate in workoutDates {
            if calendar.isDate(workoutDate, inSameDayAs: checkDate) {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else if workoutDate < checkDate {
                // Gap in streak
                break
            }
        }
        
        return streak
    }
    
    // MARK: - Splits CRUD
    
    /// Save a split to the database
    func saveSplit(_ split: Split) -> Int? {
        guard let db = database else { return nil }
        
        do {
            try db.executeUpdate(
                "INSERT INTO splits (cadence, splitDistance, splitTime) VALUES (?, ?, ?)",
                values: [split.cadence, split.splitDistance, split.splitTime]
            )
            let splitID = Int(db.lastInsertRowId)
            print("✅ Split saved with ID: \(splitID)")
            return splitID
        } catch {
            print("❌ Error saving split: \(error)")
            return nil
        }
    }
    
    /// Link a split to a workout via junction table
    func linkSplitToWorkout(splitID: Int, workoutID: Int) {
        guard let db = database else { return }
        
        do {
            try db.executeUpdate(
                "INSERT INTO workouts_has_splits (workouts_workoutID, splits_splitID) VALUES (?, ?)",
                values: [workoutID, splitID]
            )
            print("✅ Linked split \(splitID) to workout \(workoutID)")
        } catch {
            print("❌ Error linking split to workout: \(error)")
        }
    }
    
    /// Get all splits for a specific workout
    func getSplits(forWorkoutID workoutID: Int) -> [Split] {
        guard let db = database else { return [] }
        var splits: [Split] = []
        
        let sql = """
        SELECT s.* FROM splits s
        INNER JOIN workouts_has_splits whs ON s.splitID = whs.splits_splitID
        WHERE whs.workouts_workoutID = ?
        ORDER BY s.splitID ASC
        """
        
        do {
            let rs = try db.executeQuery(sql, values: [workoutID])
            while rs.next() {
                let split = Split(
                    splitID: Int(rs.int(forColumn: "splitID")),
                    cadence: rs.string(forColumn: "cadence") ?? "",
                    splitDistance: rs.string(forColumn: "splitDistance") ?? "",
                    splitTime: rs.string(forColumn: "splitTime") ?? ""
                )
                splits.append(split)
            }
        } catch {
            print("❌ Error fetching splits: \(error)")
        }
        
        return splits
    }
    
    // MARK: - Users CRUD (Additional methods)
    
    /// Create a new user in the database
    func createUser(firstName: String, lastName: String, phoneNumber: String?, 
                   email: String?, heightFeet: Int?, heightInches: Int?, 
                   spotifyAccountID: Int?) -> Int? {
        guard let db = database else { return nil }
        
        do {
            try db.executeUpdate(
                """
                INSERT INTO users (userFirstName, userLastName, phoneNumb, userEmail, 
                                  heightFeet, heightInches, spotifyAccount__accountID)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                values: [
                    firstName,
                    lastName,
                    phoneNumber ?? NSNull(),
                    email ?? NSNull(),
                    heightFeet ?? NSNull(),
                    heightInches ?? NSNull(),
                    spotifyAccountID ?? NSNull()
                ]
            )
            let userID = Int(db.lastInsertRowId)
            print("✅ User created with ID: \(userID)")
            return userID
        } catch {
            print("❌ Error creating user: \(error)")
            return nil
        }
    }
    
    /// Update an existing user's information
    func updateUser(_ user: User) -> Bool {
        guard let db = database else { return false }
        
        do {
            try db.executeUpdate(
                """
                UPDATE users 
                SET userFirstName = ?, userLastName = ?, phoneNumb = ?, 
                    userEmail = ?, heightFeet = ?, heightInches = ?, 
                    spotifyAccount__accountID = ?
                WHERE userID = ?
                """,
                values: [
                    user.firstName,
                    user.lastName,
                    user.phoneNumber ?? NSNull(),
                    user.email ?? NSNull(),
                    user.heightFeet ?? NSNull(),
                    user.heightInches ?? NSNull(),
                    user.spotifyAccountID ?? NSNull(),
                    user.userID
                ]
            )
            print("✅ User \(user.userID) updated")
            return true
        } catch {
            print("❌ Error updating user: \(error)")
            return false
        }
    }
    
    // MARK: - Playlists CRUD
    
    /// Save a playlist to the database
    func savePlaylist(_ playlist: Playlist) -> Int? {
        guard let db = database else { return nil }
        
        // Check if playlist already exists
        if let existing = getPlaylist(bySpotifyID: playlist.spotifyPlaylistID, forAccountID: playlist.spotifyAccountID) {
            // Update existing playlist
            do {
                try db.executeUpdate(
                    """
                    UPDATE playlists 
                    SET playlistName = ?, playlist_length = ?, description = ?, hrefPlaylist = ?
                    WHERE playlistID = ?
                    """,
                    values: [
                        playlist.playlistName,
                        playlist.playlistLength ?? NSNull(),
                        playlist.description ?? NSNull(),
                        playlist.hrefPlaylist ?? NSNull(),
                        existing.playlistID ?? 0
                    ]
                )
                print("✅ Updated playlist: \(playlist.playlistName)")
                return existing.playlistID
            } catch {
                print("❌ Error updating playlist: \(error)")
                return nil
            }
        }
        
        // Insert new playlist
        do {
            try db.executeUpdate(
                """
                INSERT INTO playlists 
                (playlistName, playlist_length, description, hrefPlaylist, spotifyPlaylistID, spotifyAccount_accountID)
                VALUES (?, ?, ?, ?, ?, ?)
                """,
                values: [
                    playlist.playlistName,
                    playlist.playlistLength ?? NSNull(),
                    playlist.description ?? NSNull(),
                    playlist.hrefPlaylist ?? NSNull(),
                    playlist.spotifyPlaylistID,
                    playlist.spotifyAccountID
                ]
            )
            let playlistID = Int(db.lastInsertRowId)
            print("✅ Playlist saved: \(playlist.playlistName) (ID: \(playlistID))")
            return playlistID
        } catch {
            print("❌ Error saving playlist: \(error)")
            return nil
        }
    }
    
    /// Get all playlists for a specific Spotify account
    func getPlaylists(forAccountID accountID: Int) -> [Playlist] {
        guard let db = database else { return [] }
        var playlists: [Playlist] = []
        
        let sql = "SELECT * FROM playlists WHERE spotifyAccount_accountID = ? ORDER BY playlistName ASC"
        
        do {
            let rs = try db.executeQuery(sql, values: [accountID])
            while rs.next() {
                let playlist = Playlist(
                    playlistID: Int(rs.int(forColumn: "playlistID")),
                    playlistName: rs.string(forColumn: "playlistName") ?? "",
                    playlistLength: rs.string(forColumn: "playlist_length"),
                    description: rs.string(forColumn: "description"),
                    hrefPlaylist: rs.string(forColumn: "hrefPlaylist"),
                    spotifyPlaylistID: rs.string(forColumn: "spotifyPlaylistID") ?? "",
                    spotifyAccountID: Int(rs.int(forColumn: "spotifyAccount_accountID"))
                )
                playlists.append(playlist)
            }
        } catch {
            print("❌ Error fetching playlists: \(error)")
        }
        
        return playlists
    }
    
    /// Get a specific playlist by Spotify ID
    func getPlaylist(bySpotifyID spotifyID: String, forAccountID accountID: Int) -> Playlist? {
        guard let db = database else { return nil }
        
        let sql = "SELECT * FROM playlists WHERE spotifyPlaylistID = ? AND spotifyAccount_accountID = ? LIMIT 1"
        
        do {
            let rs = try db.executeQuery(sql, values: [spotifyID, accountID])
            if rs.next() {
                return Playlist(
                    playlistID: Int(rs.int(forColumn: "playlistID")),
                    playlistName: rs.string(forColumn: "playlistName") ?? "",
                    playlistLength: rs.string(forColumn: "playlist_length"),
                    description: rs.string(forColumn: "description"),
                    hrefPlaylist: rs.string(forColumn: "hrefPlaylist"),
                    spotifyPlaylistID: rs.string(forColumn: "spotifyPlaylistID") ?? "",
                    spotifyAccountID: Int(rs.int(forColumn: "spotifyAccount_accountID"))
                )
            }
        } catch {
            print("❌ Error fetching playlist: \(error)")
        }
        
        return nil
    }
    
    /// Delete a playlist from the database
    func deletePlaylist(_ playlistID: Int) -> Bool {
        guard let db = database else { return false }
        
        do {
            try db.executeUpdate("DELETE FROM playlists WHERE playlistID = ?", values: [playlistID])
            print("✅ Playlist deleted (ID: \(playlistID))")
            return true
        } catch {
            print("❌ Error deleting playlist: \(error)")
            return false
        }
    }
    
    /// Cache playlists from Spotify API
    func cachePlaylists(_ items: [SpotifyPlaylistItem], forAccountID accountID: Int) -> Int {
        var cachedCount = 0
        
        for item in items {
            let playlist = Playlist.from(item, accountID: accountID)
            if savePlaylist(playlist) != nil {
                cachedCount += 1
            }
        }
        
        print("✅ Cached \(cachedCount) playlists for account \(accountID)")
        return cachedCount
    }
    
    // MARK: - Playlist-Song Junction Table Operations
    
    /// Link a song to a playlist (many-to-many relationship)
    func linkSongToPlaylist(songID: Int, playlistID: Int) -> Bool {
        guard let db = database else { return false }
        
        // Check if link already exists
        let checkSql = "SELECT COUNT(*) as count FROM playlists_has_songs WHERE playlists_playlistID = ? AND songs_songID = ?"
        
        do {
            let rs = try db.executeQuery(checkSql, values: [playlistID, songID])
            if rs.next() && rs.int(forColumn: "count") > 0 {
                // Link already exists, skip
                return true
            }
        } catch {
            print("❌ Error checking playlist-song link: \(error)")
            return false
        }
        
        // Insert new link
        let insertSql = "INSERT INTO playlists_has_songs (playlists_playlistID, songs_songID) VALUES (?, ?)"
        
        do {
            try db.executeUpdate(insertSql, values: [playlistID, songID])
            return true
        } catch {
            print("❌ Error linking song \(songID) to playlist \(playlistID): \(error)")
            return false
        }
    }
    
    /// Get all songs for a specific playlist
    func getSongsForPlaylist(playlistID: Int) -> [Song] {
        guard let db = database else { return [] }
        var songs: [Song] = []
        
        // Join playlists_has_songs with songs table
        let sql = """
        SELECT s.*
        FROM songs s
        INNER JOIN playlists_has_songs phs ON s.songID = phs.songs_songID
        WHERE phs.playlists_playlistID = ?
        ORDER BY s.title ASC
        """
        
        do {
            let rs = try db.executeQuery(sql, values: [playlistID])
            while rs.next() {
                let song = Song(
                    songID: Int(rs.int(forColumn: "songID")),
                    spotifyURL: rs.string(forColumn: "spotifyURL") ?? "",
                    spotifySongID: rs.string(forColumn: "spotifySongID") ?? "",
                    title: rs.string(forColumn: "title") ?? "",
                    genre: rs.string(forColumn: "genre"),
                    artist: rs.string(forColumn: "artist") ?? "",
                    album: rs.string(forColumn: "album"),
                    bpm: rs.string(forColumn: "bpm"),
                    spotifyAccountID: Int(rs.int(forColumn: "spotifyAccount_accountID"))
                )
                songs.append(song)
            }
        } catch {
            print("❌ Error fetching songs for playlist: \(error)")
        }
        
        return songs
    }
    
    /// Get songs for a playlist filtered by tempo
    func getSongsForPlaylistByTempo(playlistID: Int, targetBPM: Double, tolerance: Double) -> [Song] {
        guard let db = database else { return [] }
        var songs: [Song] = []
        
        let minBPM = targetBPM - tolerance
        let maxBPM = targetBPM + tolerance
        
        // Join playlists_has_songs with songs, filter by tempo
        let sql = """
        SELECT s.*
        FROM songs s
        INNER JOIN playlists_has_songs phs ON s.songID = phs.songs_songID
        WHERE phs.playlists_playlistID = ?
          AND s.tempo IS NOT NULL
          AND s.tempo >= ?
          AND s.tempo <= ?
        ORDER BY ABS(s.tempo - ?) ASC
        """
        
        do {
            let rs = try db.executeQuery(sql, values: [playlistID, minBPM, maxBPM, targetBPM])
            while rs.next() {
                let song = Song(
                    songID: Int(rs.int(forColumn: "songID")),
                    spotifyURL: rs.string(forColumn: "spotifyURL") ?? "",
                    spotifySongID: rs.string(forColumn: "spotifySongID") ?? "",
                    title: rs.string(forColumn: "title") ?? "",
                    genre: rs.string(forColumn: "genre"),
                    artist: rs.string(forColumn: "artist") ?? "",
                    album: rs.string(forColumn: "album"),
                    bpm: rs.string(forColumn: "bpm"),
                    spotifyAccountID: Int(rs.int(forColumn: "spotifyAccount_accountID"))
                )
                songs.append(song)
            }
        } catch {
            print("❌ Error fetching tempo-matched songs for playlist: \(error)")
        }
        
        return songs
    }
    
    /// Remove link between song and playlist
    func unlinkSongFromPlaylist(songID: Int, playlistID: Int) -> Bool {
        guard let db = database else { return false }
        
        let sql = "DELETE FROM playlists_has_songs WHERE playlists_playlistID = ? AND songs_songID = ?"
        
        do {
            try db.executeUpdate(sql, values: [playlistID, songID])
            return true
        } catch {
            print("❌ Error unlinking song from playlist: \(error)")
            return false
        }
    }
    
    /// Clear all songs from a playlist
    func clearPlaylistSongs(playlistID: Int) -> Bool {
        guard let db = database else { return false }
        
        let sql = "DELETE FROM playlists_has_songs WHERE playlists_playlistID = ?"
        
        do {
            try db.executeUpdate(sql, values: [playlistID])
            print("✅ Cleared all songs from playlist \(playlistID)")
            return true
        } catch {
            print("❌ Error clearing playlist songs: \(error)")
            return false
        }
    }
    
    
}
