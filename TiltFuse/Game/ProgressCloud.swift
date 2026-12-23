import Foundation
import Combine
import CloudKit

/// CloudKit objects stay on this actor. No game tick awaits network I/O.
private actor ProgressTransport {
    private lazy var container = CKContainer(identifier: "iCloud.com.talhaates.droprush")
    private let recordID = CKRecord.ID(recordName: "progress-v1")
    private let type = "RushProgress"

    func exchange(collection: CollectionProgress, career: CareerProgress, owner: String?,
                  buying item: Cosmetic?) async throws -> (String, ProgressSnapshot) {
        guard try await container.accountStatus() == .available else { throw CloudFailure.unavailable }
        let user = try await container.userRecordID().recordName
        guard owner == nil || owner == user else { throw CloudFailure.changedAccount }
        let local = ProgressSnapshot(collection: collection, career: career,
                                     records: ProgressSnapshot.recordValues())
        let database = container.privateCloudDatabase
        do {
            for _ in 0..<4 {
                try Task.checkCancellation()
                let record: CKRecord
                let remote: ProgressSnapshot?
                do {
                    let fetched = try await database.record(for: recordID)
                    guard fetched.recordType == type, let bytes = fetched["payload"] as? Data
                    else { throw CloudFailure.unreadable }
                    remote = try ProgressSnapshot.decode(bytes)
                    record = fetched
                } catch let error as CKError where error.code == .unknownItem {
                    // A missing record is different from a damaged or newer record.
                    record = CKRecord(recordType: type, recordID: recordID)
                    remote = nil
                }
                let candidate = local.merged(with: remote, buying: item)
                guard try await container.userRecordID().recordName == user else { throw CloudFailure.changedAccount }
                try Task.checkCancellation()
                if candidate == remote { return (user, candidate) }
                record["payload"] = try candidate.encoded() as NSData
                do {
                    let reply = try await database.modifyRecords(saving: [record], deleting: [],
                        savePolicy: .ifServerRecordUnchanged, atomically: false)
                    guard let saved = reply.saveResults[recordID] else { throw CloudFailure.unavailable }
                    _ = try saved.get()
                    return (user, candidate)
                } catch let error as CKError where error.code == .serverRecordChanged {
                    continue
                }
            }
            throw CloudFailure.conflict
        } catch let error as CKError where error.code == .networkUnavailable ||
            error.code == .networkFailure {
            // The current account has already been verified above. Never
            // defer a debit for unavailable, changed or unreadable accounts.
            throw CloudFailure.connection
        }
    }
}

@MainActor
final class ProgressCloud: ObservableObject {
    private static let ownerKey = "droprush.cloud.owner.v1"
    private static let enabledKey = "droprush.cloud.sync.v1"
    private static let deferredSpentKey = "droprush.cloud.deferredSpent.v1"
    private let transport = ProgressTransport()
    private weak var collection: CollectionStore?
    private weak var career: CareerStore?
    private var owner = UserDefaults.standard.string(forKey: ownerKey)
    private var playing = false
    private var pending: ProgressSnapshot?
    private var retryWhenIdle = false
    @Published private(set) var enabled = UserDefaults.standard.bool(forKey: enabledKey)
    @Published private(set) var status = CloudCopy.local
    @Published private(set) var lastSync: Date?
    var busy: Bool { status == .working }
    var linked: Bool { owner != nil }

    func attach(collection: CollectionStore, career: CareerStore) {
        self.collection = collection
        self.career = career
        installWallet()
    }

    private func installWallet() {
        let route = WalletRoute.route(enabled: enabled, linked: linked)
        if route == .local {
            collection?.purchaseHandler = nil
        } else {
            collection?.purchaseHandler = { [weak self] item in
                guard let self, self.enabled else { return false }
                // Allow the foreground refresh to finish before a purchase.
                while self.busy {
                    do { try await Task.sleep(for: .milliseconds(150)) } catch { return false }
                    guard self.enabled, !self.playing else { return false }
                }
                return await self.exchange(buying: item)
            }
        }
        if !enabled { status = linked ? .paused : .local }
    }

    func setEnabled(_ value: Bool) {
        guard !busy, enabled != value else { return }
        enabled = value
        UserDefaults.standard.set(value, forKey: Self.enabledKey)
        installWallet()
        if enabled { refresh() }
    }

    func setPlaying(_ value: Bool) {
        guard playing != value else { return }
        playing = value
        if !value {
            if let pending {
                apply(pending)
                self.pending = nil
            }
            refresh()
        }
    }

    func refresh() {
        guard enabled, !playing else { return }
        guard !busy else { retryWhenIdle = true; return }
        Task { [weak self] in _ = await self?.exchange(buying: nil) }
    }

    private func apply(_ snapshot: ProgressSnapshot) {
        collection?.merge(snapshot.collection)
        career?.merge(snapshot.career)
        snapshot.applyRecords()
    }

    private func exchange(buying item: Cosmetic?) async -> Bool {
        guard enabled, !busy, !playing, let collection, let career else { return false }
        status = .working
        defer {
            if retryWhenIdle {
                retryWhenIdle = false
                refresh()
            }
        }
        do {
            let (user, snapshot) = try await transport.exchange(collection: collection.progress,
                career: career.progress, owner: owner, buying: item)
            owner = user
            UserDefaults.standard.set(user, forKey: Self.ownerKey)
            // Only a confirmed exchange resets this device's deferred budget.
            UserDefaults.standard.removeObject(forKey: Self.deferredSpentKey)
            if playing { pending = snapshot } else { apply(snapshot) }
            status = .synced
            lastSync = .now
            return item.map { snapshot.collection.owns($0) && !playing } ?? true
        } catch CloudFailure.connection {
            status = .offline
            if let item { return deferPurchase(item, collection: collection) }
        } catch CloudFailure.changedAccount {
            status = .account
        } catch CloudFailure.unreadable {
            status = .invalid
        } catch {
            status = .offline
        }
        return false
    }

    private func deferPurchase(_ item: Cosmetic, collection: CollectionStore) -> Bool {
        guard enabled, linked, !playing, case .price(let cost) = item.gate else { return false }
        if collection.progress.owns(item) { return true }
        let defaults = UserDefaults.standard
        let spent = defaults.integer(forKey: Self.deferredSpentKey)
        guard DeferredWallet.permits(cost: cost, spent: spent, balance: collection.progress.balance,
                                     linked: linked) else { return false }
        // Reserve the local budget before recording the purchase. A crash
        // between writes can only leave a smaller allowance, not a free item.
        defaults.set(spent + cost, forKey: Self.deferredSpentKey)
        if collection.deferredPurchase(item) { return true }
        defaults.set(spent, forKey: Self.deferredSpentKey)
        return false
    }

    // Transitional compatibility: the Antigravity branch removes the only
    // export caller in CloudSettings. Delete this method at integration.
    func export() -> Data? {
        guard let collection, let career else { return nil }
        let latest = ProgressSnapshot(collection: collection.progress, career: career.progress,
                                      records: ProgressSnapshot.recordValues())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(latest)
    }
}
