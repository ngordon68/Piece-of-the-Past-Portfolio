//
//  ScreenshotMode.swift
//  GuessTheMemory
//

#if DEBUG
import CoreLocation
import ImageIO
import SwiftUI

/// Debug builds only: opens the app straight onto one screen with a believable
/// history behind it, so the App Store screenshots can be retaken with one command
/// instead of by hand. Launch with `-screenshot menu|game|solved|calendar|privacy|paywall`,
/// and optionally `-screenshotPhoto <path to a photo on the Mac>` to use a real
/// memory instead of the built-in scene. The photo is read at launch, never bundled.
///
/// Without the argument this does nothing, and none of it exists in a release build.
@MainActor
enum ScreenshotMode {
    enum Scene: String {
        case menu, game, solved, calendar, privacy, paywall
    }

    static let scene: Scene? = argument("-screenshot").flatMap(Scene.init(rawValue:))

    /// The paywall's price, given with `-screenshotPrice`, since a simulator launched
    /// from the command line has no StoreKit configuration to load one from.
    static let price: String? = scene == .paywall ? (argument("-screenshotPrice") ?? "$1.99") : nil

    /// The day's photo, presented as a library memory from a year ago today so the
    /// reveal shows its "years ago" line. A supplied photo keeps its own GPS, so the
    /// reveal can name the real place.
    static let photo: DailyPhoto = {
        let yearAgo = Calendar.current.date(byAdding: .year, value: -1, to: .now)
        guard let path = argument("-screenshotPhoto"),
              let image = UIImage(contentsOfFile: path) else {
            return DailyPhoto(image: DefaultPuzzleImage.make(), creationDate: yearAgo,
                              source: .photoLibrary)
        }
        return DailyPhoto(image: image, creationDate: yearAgo,
                          location: location(inPhotoAt: path), source: .photoLibrary)
    }()

    /// Where the share card is written in the solved scene, for the capture script to
    /// collect. Inside the app's own container.
    static var shareCardURL: URL {
        URL.documentsDirectory.appending(path: "ShareCard.png")
    }

    static func exportShareCard(_ image: UIImage) {
        guard scene == .solved, let data = image.pngData() else { return }
        try? data.write(to: shareCardURL)
    }

    private static func argument(_ name: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: name),
              arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    private static func location(inPhotoAt path: String) -> CLLocation? {
        guard let source = CGImageSourceCreateWithURL(URL(filePath: path) as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let gps = properties[kCGImagePropertyGPSDictionary] as? [CFString: Any],
              let latitude = gps[kCGImagePropertyGPSLatitude] as? Double,
              let longitude = gps[kCGImagePropertyGPSLongitude] as? Double else { return nil }
        let north = (gps[kCGImagePropertyGPSLatitudeRef] as? String) != "S"
        let east = (gps[kCGImagePropertyGPSLongitudeRef] as? String) != "W"
        return CLLocation(latitude: north ? latitude : -latitude,
                          longitude: east ? longitude : -longitude)
    }

    /// Fills in a streak and some history, and lays out today's board.
    static func seed() {
        guard let scene else { return }
        let store = DailyStore.shared
        let today = DailyPuzzle.today

        // A twelve-day streak, then a scattering of earlier days, one played late.
        let history = Array(1...12) + [14, 15, 17, 19, 20, 22, 23, 25, 26]
        for back in history {
            store.record(day: today - back,
                         moves: 18 + (back * 7) % 23,
                         seconds: TimeInterval(70 + (back * 37) % 150),
                         peeks: back % 3,
                         isReplay: back == 19)
        }

        switch scene {
        case .game:
            // Most of the picture already together, a few pieces still to find —
            // all in the bottom half, so faces in a real photo stay whole.
            var slots = Array(0..<PuzzleGame.pieceCount)
            for (piece, slot) in [9: 14, 14: 11, 11: 12, 12: 15, 15: 9] {
                slots[piece] = slot
            }
            store.saveProgress(day: today, slots: slots, moves: 23,
                               elapsed: 96, peeksUsed: 1)
        case .solved:
            store.saveProgress(day: today, slots: Array(0..<PuzzleGame.pieceCount), moves: 31,
                               elapsed: 134, peeksUsed: 1)
        case .menu, .calendar, .privacy, .paywall:
            store.clearProgress()
        }
    }

    /// Opens the scene's screen from the menu.
    static func open(in model: MainMenuViewModel) {
        switch scene {
        case .game, .solved:
            model.route = GameRoute(mode: .daily(day: DailyPuzzle.today), photo: photo)
        case .calendar:
            model.showingCalendar = true
        case .privacy:
            model.showingExplainer = true
        case .paywall:
            model.showingPaywall = true
        case .menu, nil:
            break
        }
    }
}
#endif
