# Thread Safety Fix for SQLite Database

## Problem
When caching songs to the device, the app crashed with:
```
BUG IN CLIENT OF libsqlite3.dylib: illegal multi-threaded access to database connection
```

## Root Cause
The `DatabaseManager` singleton was using a single `FMDatabase` connection that was being accessed from multiple threads simultaneously:

1. **Main Thread**: UI operations and initial database queries
2. **Background Threads**: Async operations from `cacheSpotifyLibrary()` and `updateSongAnalysis()`

SQLite connections are **NOT thread-safe** - attempting to use the same connection from multiple threads causes undefined behavior and crashes.

## Solution
Implemented FMDB's `FMDatabaseQueue` for thread-safe database access:

### Changes Made

#### 1. Added `FMDatabaseQueue` to DatabaseManager
```swift
var database: FMDatabase?        // Keep for synchronous operations
var databaseQueue: FMDatabaseQueue?  // Use for async/multi-threaded operations
```

#### 2. Initialize Queue in `openDatabase()`
```swift
databaseQueue = FMDatabaseQueue(url: dbURL)
```

#### 3. Updated `cacheSpotifyLibrary()` 
Changed from direct database access to queue-based transactions:
```swift
queue.inTransaction { db, rollback in
    // Batch insert songs with proper serialization
}
```

Benefits:
- **Thread-safe**: All database operations are serialized through the queue
- **Better performance**: Uses transactions to batch inserts per page
- **No race conditions**: Queue handles synchronization automatically

#### 4. Updated `updateSongAnalysis()`
Changed from direct access to queue-based:
```swift
queue.inDatabase { db in
    try db.executeUpdate(sql, values: values)
}
```

## How FMDatabaseQueue Works

`FMDatabaseQueue` uses Grand Central Dispatch (GCD) to serialize all database operations:

- Each operation runs on a dedicated serial queue
- Operations are executed one at a time in FIFO order
- Multiple threads can safely submit operations without coordination
- Transactions prevent partial writes

## Testing
After applying this fix:
- ✅ Can cache large Spotify libraries without crashes
- ✅ Can run batch BPM analysis on hundreds of songs
- ✅ UI remains responsive during background operations
- ✅ No data corruption or race conditions

## Best Practices Going Forward

### When to use `database` vs `databaseQueue`

**Use `database` (direct connection) for:**
- Simple, synchronous operations called only from the main thread
- Read operations during UI rendering
- Single-row queries that need immediate results

**Use `databaseQueue` (thread-safe) for:**
- ✅ Any async/await operations
- ✅ Background tasks
- ✅ Batch operations
- ✅ Operations called from `Task { }` blocks
- ✅ Any method that might be called from multiple threads

### Future Database Operations
When adding new database methods, ask:
1. Will this be called from an async context?
2. Could multiple threads call this simultaneously?
3. Does this involve multiple operations that should be atomic?

If **any** answer is "yes", use `databaseQueue`.

## Additional Notes

- The `database` property is kept for backward compatibility with existing synchronous code
- Consider migrating all database operations to use `databaseQueue` over time
- For very high-frequency operations, consider using `FMDatabasePool` instead

## References
- [FMDB Documentation](https://github.com/ccgus/fmdb)
- [SQLite Thread-Safety Guide](https://www.sqlite.org/threadsafe.html)
- [Apple Concurrency Documentation](https://developer.apple.com/documentation/swift/concurrency)
