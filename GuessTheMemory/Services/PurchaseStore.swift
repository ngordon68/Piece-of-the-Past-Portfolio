//
//  PurchaseStore.swift
//  GuessTheMemory
//

import os
import StoreKit
import SwiftUI

/// The one thing for sale: a one-time unlock of Free Play. The daily stays free.
///
/// Ownership is cached in UserDefaults so the menu draws the right card instantly,
/// then confirmed against StoreKit's signed entitlements, which also catches a refund.
@Observable
@MainActor
final class PurchaseStore {
    static let shared = PurchaseStore()

    /// Must match the non-consumable set up in App Store Connect and in
    /// `Piece of the Past: Jigsaw.storekit`.
    static let freePlayID = "2026"

    /// TestFlight only: treats Free Play as owned so testers skip the paywall.
    /// Set back to `false` before submitting to App Review.
    static let paywallDisabled = false

    private(set) var product: Product?
    private(set) var ownsFreePlay: Bool
    private(set) var isPurchasing = false
    private(set) var isLoadingProduct = false
    /// The product couldn't be fetched, so the paywall offers a retry rather than
    /// sitting on "Loading…" for good.
    private(set) var productUnavailable = false
    private(set) var errorMessage: String?

    /// The storefront's localised price, nil until the product has loaded.
    var freePlayPrice: String? {
        #if DEBUG
        if let price = ScreenshotMode.price { return price }
        #endif
        return product?.displayPrice
    }

    private let defaults: UserDefaults
    private let ownedKey = "purchases.freePlay.owned"
    private var updates: Task<Void, Never>?
    private let log = Logger(subsystem: "com.GuessTheMemory", category: "Purchases")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        ownsFreePlay = Self.paywallDisabled || defaults.bool(forKey: ownedKey)
        // Purchases can land outside the paywall: Ask to Buy approvals, a purchase
        // on another device, a refund. Listening from launch keeps the card honest.
        updates = Task { [weak self] in
            for await result in StoreKit.Transaction.updates {
                await self?.handle(result)
            }
        }
    }

    /// Fetches the product for its localised price, and re-checks ownership.
    func refresh() async {
        #if DEBUG
        // The screenshot price stands in for the product, so don't go looking for it.
        if ScreenshotMode.price != nil { return }
        #endif
        if product == nil {
            await loadProduct()
        }

        var owned = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.freePlayID,
               transaction.revocationDate == nil {
                owned = true
            }
        }
        setOwned(owned)
    }

    /// An empty result isn't an error to StoreKit, but it is to us: it almost always
    /// means the ID doesn't match App Store Connect, the product isn't cleared for
    /// sale, or the Paid Apps agreement isn't active yet. Log it so it's findable.
    private func loadProduct() async {
        guard !isLoadingProduct else { return }
        isLoadingProduct = true
        defer { isLoadingProduct = false }

        do {
            product = try await Product.products(for: [Self.freePlayID]).first
            if product == nil {
                log.error("App Store returned no product for \(Self.freePlayID, privacy: .public)")
            }
        } catch {
            log.error("Loading \(Self.freePlayID, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
        }
        productUnavailable = product == nil
        errorMessage = productUnavailable ? "Couldn't load Free Play from the App Store." : nil
    }

    /// Tries the product again after a failed load.
    func retryLoading() async {
        errorMessage = nil
        await loadProduct()
    }

    func purchase() async {
        guard let product, !isPurchasing else { return }
        isPurchasing = true
        errorMessage = nil
        defer { isPurchasing = false }

        do {
            switch try await product.purchase() {
            case .success(let result):
                await handle(result)
            case .pending:
                errorMessage = "Your purchase is waiting for approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = "The purchase couldn't be completed. Please try again."
        }
    }

    /// App Review requires a way back to a non-consumable on a new device.
    func restore() async {
        errorMessage = nil
        do {
            try await AppStore.sync()
        } catch {
            errorMessage = "Couldn't reach the App Store. Please try again."
            return
        }
        await refresh()
        if !ownsFreePlay {
            errorMessage = "No previous purchase was found for this Apple Account."
        }
    }

    private func handle(_ result: VerificationResult<StoreKit.Transaction>) async {
        // An unverified transaction unlocks nothing.
        guard case .verified(let transaction) = result else { return }
        if transaction.productID == Self.freePlayID {
            setOwned(transaction.revocationDate == nil)
        }
        await transaction.finish()
    }

    private func setOwned(_ owned: Bool) {
        ownsFreePlay = owned || Self.paywallDisabled
        defaults.set(owned, forKey: ownedKey)
    }
}
