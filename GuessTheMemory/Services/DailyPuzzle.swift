//
//  DailyPuzzle.swift
//  GuessTheMemory
//

import CoreLocation
import MapKit
import Photos
import SwiftUI
import UIKit

/// Chooses each day's photo — one memory from this date in a past year — and owns the
/// calendar arithmetic the rest of the app dates puzzles by.
enum DailyPuzzle {
    /// How many times a player may peek at the finished picture during a daily.
    static let maxPeeks = 3

    // MARK: - Days

    /// Days elapsed since the reference date in the player's own calendar. The daily
    /// turns over at local midnight, so the date shown on the menu and the puzzle the
    /// player gets can never disagree.
    static var today: Int { day(containing: .now) }

    static func day(containing date: Date) -> Int {
        let calendar = Calendar.current
        let reference = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        return calendar.dateComponents([.day], from: reference,
                                       to: calendar.startOfDay(for: date)).day ?? 0
    }

    static func date(for day: Int) -> Date {
        let calendar = Calendar.current
        let reference = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        return calendar.date(byAdding: .day, value: day, to: reference) ?? .now
    }

    /// The local midnight that retires the current puzzle.
    static var nextReset: Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)) ?? .now
    }

    static func formatted(seconds: TimeInterval) -> String {
        Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond))
    }

    // MARK: - Permission

    static var authorizationStatus: PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    /// True before the system prompt has ever been shown, which is when our own
    /// explainer screen is worth showing.
    static var needsPermissionExplainer: Bool { authorizationStatus == .notDetermined }

    @discardableResult
    static func requestAccess() async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        // `.limited` is fine — we just draw from the smaller set the player allowed.
        return status == .authorized || status == .limited
    }

    private static func isAuthorized() async -> Bool {
        switch authorizationStatus {
        case .authorized, .limited: true
        case .notDetermined: await requestAccess()
        default: false
        }
    }

    // MARK: - Choosing the day's photo

    /// Resolving a photo means a library fetch and a decode, so hold the result for as
    /// long as the day lasts.
    @MainActor
    private static var cached: (day: Int, photo: DailyPhoto)?

    @MainActor
    static func photo(for day: Int) async -> DailyPhoto {
        if let cached, cached.day == day { return cached.photo }
        let resolved = await resolve(day: day)
        cached = (day, resolved)
        return resolved
    }

    @MainActor
    private static func resolve(day: Int) async -> DailyPhoto {
        guard await isAuthorized() else {
            return DailyPhoto(image: DefaultPuzzleImage.make(),
                              source: .builtIn(reason: .accessDenied))
        }

        let target = date(for: day)
        // Widen the net a step at a time: the exact date first, so most days are a true
        // "on this day", and only loosen when that year's date has nothing in it.
        for window in MemoryWindow.allCases {
            let assets = candidates(around: target, window: window)
            if let photo = await firstLoadable(from: assets, day: day) {
                return photo
            }
        }

        // Nothing near this date in any past year: fall back to whichever of the
        // player's photos sit closest to it on the calendar, still picked by the day.
        if let photo = await firstLoadable(from: closestToDate(target), day: day) {
            return photo
        }

        let narrowed = !PhotoSourceStore.shared.source.isEntireLibrary
        return DailyPhoto(image: DefaultPuzzleImage.make(),
                          source: .builtIn(reason: narrowed ? .nothingInSelection : .noMemories))
    }

    /// The photo a finished daily was actually solved with, for showing it again.
    /// Returns nil when that photo is gone — deleted, or no longer visible to the app —
    /// rather than quietly showing a different one.
    ///
    /// Never touches the cache, so looking back at an old day doesn't evict today's pick.
    @MainActor
    static func photo(for result: DailyResult) async -> DailyPhoto? {
        if let cached, cached.day == result.day,
           result.photo == nil || cached.photo.reference == result.photo {
            return cached.photo
        }

        switch result.photo {
        case .library(let id):
            guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject else {
                return nil
            }
            return await load(asset)
        case .builtIn:
            return DailyPhoto(image: DefaultPuzzleImage.make(), source: .builtIn(reason: .noMemories))
        case nil:
            // Recorded before the photo was remembered: choosing the day again is the
            // best that can be done.
            return await resolve(day: result.day)
        }
    }

    /// Called when the player changes which albums the daily may use — the day's photo
    /// was chosen under the old rules and has to be chosen again.
    @MainActor
    static func invalidateCache() {
        cached = nil
    }

    /// How far out to look when "on this day" comes up empty.
    private enum MemoryWindow: CaseIterable {
        case exactDay
        case nearbyDays
        case sameWeek
        case sameMonth
    }

    @MainActor
    private static func candidates(around date: Date, window: MemoryWindow) -> [PHAsset] {
        let calendar = Calendar.current
        let ranges = (1...30).compactMap { yearsBack -> (Date, Date)? in
            guard let anchor = calendar.date(byAdding: .year, value: -yearsBack, to: date) else { return nil }
            return self.range(for: window, around: anchor, calendar: calendar)
        }
        guard !ranges.isEmpty else { return [] }

        let dates = NSCompoundPredicate(orPredicateWithSubpredicates: ranges.map {
            NSPredicate(format: "creationDate >= %@ AND creationDate < %@", $0.0 as NSDate, $0.1 as NSDate)
        })
        return assets(matching: dates)
    }

    /// How many of the nearest photos the last-resort fallback draws from, so the
    /// pick still varies from day to day.
    private static let closestPoolSize = 10

    /// The player's photos from before `date`, nearest first by day of the year,
    /// ignoring the year — so a photo from mid-March is "close" to a March 14th
    /// daily whichever year it was taken in.
    @MainActor
    private static func closestToDate(_ date: Date) -> [PHAsset] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        let earlier = NSPredicate(format: "creationDate < %@", start as NSDate)
        let target = calendar.ordinality(of: .day, in: .year, for: start) ?? 1

        func distance(_ asset: PHAsset) -> Int? {
            guard let created = asset.creationDate,
                  let day = calendar.ordinality(of: .day, in: .year, for: created) else { return nil }
            let gap = abs(day - target)
            // Wrap around the new year: December 30th sits close to January 2nd.
            return min(gap, 366 - gap)
        }

        return assets(matching: earlier)
            .compactMap { asset in distance(asset).map { (asset, $0) } }
            .sorted { $0.1 < $1.1 }
            .prefix(closestPoolSize)
            .map(\.0)
    }

    /// Images from the player's chosen source matching `predicate`, without
    /// screenshots and with each photo listed once.
    @MainActor
    private static func assets(matching predicate: NSPredicate) -> [PHAsset] {
        let options = PHFetchOptions()
        options.includeHiddenAssets = false
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]

        var assets: [PHAsset] = []
        // Screenshots are dropped in Swift rather than in the predicate:
        // `mediaSubtypes` is awkward to express as a bitwise predicate.
        func take(_ result: PHFetchResult<PHAsset>) {
            result.enumerateObjects { asset, _, _ in
                if !asset.mediaSubtypes.contains(.photoScreenshot) {
                    assets.append(asset)
                }
            }
        }

        let collections = PhotoSourceStore.shared.selectedCollections()
        if collections.isEmpty {
            options.predicate = predicate
            take(PHAsset.fetchAssets(with: .image, options: options))
        } else {
            // Fetching per album means the media type has to ride along in the
            // predicate, since `fetchAssets(in:)` takes no type argument.
            options.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
                NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue),
                predicate,
            ])
            for collection in collections {
                take(PHAsset.fetchAssets(in: collection, options: options))
            }
            // A photo can sit in several chosen albums; it should only get one ticket.
            var seen = Set<String>()
            assets = assets.filter { seen.insert($0.localIdentifier).inserted }
        }
        return assets
    }

    private static func range(for window: MemoryWindow,
                              around anchor: Date,
                              calendar: Calendar) -> (Date, Date)? {
        let start = calendar.startOfDay(for: anchor)
        switch window {
        case .exactDay:
            guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
            return (start, end)
        case .nearbyDays:
            guard let from = calendar.date(byAdding: .day, value: -3, to: start),
                  let to = calendar.date(byAdding: .day, value: 4, to: start) else { return nil }
            return (from, to)
        case .sameWeek:
            guard let week = calendar.dateInterval(of: .weekOfYear, for: anchor) else { return nil }
            return (week.start, week.end)
        case .sameMonth:
            guard let month = calendar.dateInterval(of: .month, for: anchor) else { return nil }
            return (month.start, month.end)
        }
    }

    /// Takes the day's deterministic pick, then walks the same stable order if a photo
    /// won't load — an iCloud-only asset on a bad connection shouldn't cost a player
    /// their daily.
    @MainActor
    private static func firstLoadable(from assets: [PHAsset], day: Int) async -> DailyPhoto? {
        for asset in ordered(assets, seed: day).prefix(5) {
            if let photo = await load(asset) { return photo }
        }
        return nil
    }

    private static func load(_ asset: PHAsset) async -> DailyPhoto? {
        guard let data = await imageData(for: asset), let image = UIImage(data: data) else { return nil }
        return DailyPhoto(image: image,
                          creationDate: asset.creationDate,
                          location: asset.location,
                          source: .photoLibrary,
                          assetID: asset.localIdentifier)
    }

    /// Sorting on `localIdentifier` before the seeded draw is what keeps a day's pick
    /// stable: adding or deleting unrelated photos no longer shifts the choice, the way
    /// a creation-date index would.
    private static func ordered(_ assets: [PHAsset], seed: Int) -> [PHAsset] {
        let sorted = assets.sorted { $0.localIdentifier < $1.localIdentifier }
        guard !sorted.isEmpty else { return [] }
        var generator = SeededGenerator(seed: UInt64(bitPattern: Int64(seed)))
        let start = Int(generator.next() % UInt64(sorted.count))
        // Rotating rather than indexing leaves a stable order to fall through.
        return Array(sorted[start...] + sorted[..<start])
    }

    private static func imageData(for asset: PHAsset) async -> Data? {
        await withTimeout(seconds: 8) {
            await withCheckedContinuation { continuation in
                let options = PHImageRequestOptions()
                options.isNetworkAccessAllowed = true
                options.deliveryMode = .highQualityFormat
                // Unlike `requestImage`, this handler is called exactly once.
                PHImageManager.default().requestImageDataAndOrientation(for: asset,
                                                                        options: options) { data, _, _, _ in
                    continuation.resume(returning: data)
                }
            }
        }
    }

    /// Races work against a timer, so an iCloud fetch that never returns can't hang the
    /// daily — the caller simply moves on to the next candidate.
    private static func withTimeout<T: Sendable>(seconds: Double,
                                                 operation: @escaping @Sendable () async -> T?) async -> T? {
        await withTaskGroup(of: T?.self) { group in
            group.addTask { await operation() }
            group.addTask {
                try? await Task.sleep(for: .seconds(seconds))
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }

    // MARK: - The reveal

    /// "3 years ago today", or nil when we don't know when the photo was taken.
    static func yearsAgo(creationDate: Date?, day: Int) -> Int? {
        guard let creationDate else { return nil }
        let calendar = Calendar.current
        let years = calendar.dateComponents([.year],
                                            from: calendar.startOfDay(for: creationDate),
                                            to: calendar.startOfDay(for: date(for: day))).year
        guard let years, years > 0 else { return nil }
        return years
    }

    /// Reverse-geocodes the photo's location. Returns nil when there is no location or
    /// the lookup fails, and the reveal simply omits the line.
    ///
    /// `CLGeocoder` is deprecated as of iOS 26, so MapKit's replacement is used where it
    /// exists — it also hands back exactly the string we want, "Cupertino, CA". Older
    /// systems fall back to the geocoder and assemble the same string themselves.
    @MainActor
    static func placeName(for location: CLLocation?) async -> String? {
        guard let location else { return nil }
        if #available(iOS 26.0, *) {
            guard let request = MKReverseGeocodingRequest(location: location),
                  let item = try? await request.mapItems.first else { return nil }
            return item.addressRepresentations?.cityWithContext ?? item.address?.shortAddress
        } else {
            return await legacyPlaceName(for: location)
        }
    }

    @available(iOS, deprecated: 26.0)
    @MainActor
    private static func legacyPlaceName(for location: CLLocation) async -> String? {
        guard let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first else {
            return nil
        }
        // Region for home-country places ("Cupertino, CA"), country for anywhere else.
        let context = placemark.isoCountryCode == Locale.current.region?.identifier
            ? placemark.administrativeArea
            : placemark.country
        let parts = [placemark.locality ?? placemark.name, context].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}
