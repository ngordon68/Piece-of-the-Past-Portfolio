//
//  PieceFeedback.swift
//  GuessTheMemory
//

import AVFoundation
import UIKit

/// The sound and feel of a cardboard piece being picked up off, and set down on, a
/// wooden table.
///
/// Vibration and sound are driven together from one place so the two always land on
/// the same moment — a piece that thuds without a click, or the reverse, reads as a bug.
///
/// Real pieces never make the same sound twice, so each cue has several recorded
/// variants, never plays the same one back to back, and is nudged in pitch and level
/// every time. Without that, a run of quick moves sounds like a machine.
@MainActor
final class PieceFeedback {
    static let shared = PieceFeedback()

    enum Cue {
        /// Picking a piece up, or putting it back down untouched.
        case lift
        /// Seating a piece in a new slot.
        case place

        /// Variants are bundled as `<name>1.wav`, `<name>2.wav`, …
        fileprivate var soundName: String {
            switch self {
            case .lift: "PieceLift"
            case .place: "PiecePlace"
            }
        }
    }

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private var variants: [Cue: [AVAudioPlayer]] = [:]
    private var lastVariant: [Cue: Int] = [:]

    private init() {
        // `.ambient` keeps the clicks silent when the ring switch is off and lets
        // whatever the player is already listening to keep playing underneath.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)

        for cue in [Cue.lift, .place] {
            variants[cue] = (1...).lazy
                .map { self.makePlayer(named: "\(cue.soundName)\($0)") }
                .prefix { $0 != nil }
                .compactMap { $0 }
        }
    }

    /// Spins up the Taptic Engine ahead of time. Without this the very first tap of a
    /// game arrives noticeably late.
    func prepare() {
        lightImpact.prepare()
        mediumImpact.prepare()
    }

    func play(_ cue: Cue) {
        // How hard this particular touch was. The sound and the tap share it, so a
        // firmer set-down is both louder and felt more.
        let force = Float.random(in: 0.8...1)

        switch cue {
        case .lift: lightImpact.impactOccurred(intensity: CGFloat(0.7 * force))
        case .place: mediumImpact.impactOccurred(intensity: CGFloat(force))
        }

        guard let pool = variants[cue], !pool.isEmpty else { return }
        var index = Int.random(in: 0..<pool.count)
        if pool.count > 1, index == lastVariant[cue] {
            index = (index + 1) % pool.count
        }
        lastVariant[cue] = index

        let player = pool[index]
        // Rewinding rather than spawning a player lets quick successive moves retrigger
        // the sound instead of stacking copies of it.
        player.currentTime = 0
        player.volume = force
        player.rate = Float.random(in: 0.94...1.06)
        player.play()
    }

    private func makePlayer(named name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        // Must be set before preparing, or `rate` is ignored.
        player.enableRate = true
        player.prepareToPlay()
        return player
    }
}
