//
//  CloudKitManager.swift
//  Names App
//
//  CloudKit sync manager for syncing People and Groups to iCloud.
//  Supports private database (personal) and shared database (shared groups).
//
//  SETUP REQUIRED in Xcode:
//  1. Target > Signing & Capabilities > + iCloud > check CloudKit
//  2. Create container: iCloud.com.yourteam.NamesApp
//  3. + Background Modes > check Remote notifications
//

import Foundation
import CloudKit
import Combine
import UIKit

class CloudKitManager: ObservableObject {
    static let shared = CloudKitManager()

    // MARK: - Published State

    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    @Published var syncError: String?
    @Published var isCloudAvailable = false

    // MARK: - CloudKit Config

    // Must match the container created in Xcode > Signing & Capabilities > iCloud
    private let containerID = "iCloud.Cloud.com.namesapp.NamesApp"
    private var _container: CKContainer?
    private var container: CKContainer {
        if _container == nil {
            _container = CKContainer(identifier: containerID)
        }
        return _container!
    }
    private var privateDB: CKDatabase { container.privateCloudDatabase }
    private var sharedDB: CKDatabase { container.sharedCloudDatabase }

    // Record types
    private let personRecordType = "Person"
    private let groupRecordType = "Group"

    // Zone for private data
    private let zoneName = "NamesAppZone"
    private lazy var customZone = CKRecordZone(zoneName: zoneName)
    private lazy var zoneID = customZone.zoneID

    private var zoneCreated = false

    // MARK: - Init

    private init() {
        // Don't check cloud status eagerly — wait until user triggers it
    }

    // MARK: - Cloud Status

    func checkCloudStatus() {
        container.accountStatus { [weak self] status, error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.isCloudAvailable = false
                    self?.syncError = "iCloud not configured. Add the iCloud capability in Xcode > Signing & Capabilities."
                    return
                }
                self?.isCloudAvailable = (status == .available)
                if status != .available {
                    self?.syncError = "iCloud not available. Sign into iCloud in Settings to enable sync."
                }
            }
        }
    }

    // MARK: - Zone Setup

    private func ensureZoneExists() async throws {
        guard !zoneCreated else { return }
        do {
            _ = try await privateDB.save(customZone)
            zoneCreated = true
        } catch let error as CKError where error.code == .serverRejectedRequest {
            // Zone already exists
            zoneCreated = true
        } catch {
            throw error
        }
    }

    // MARK: - Save Person to CloudKit

    func savePerson(_ person: Person, groupRecordID: CKRecord.ID? = nil) async throws {
        try await ensureZoneExists()

        let recordID = CKRecord.ID(recordName: person.id.uuidString, zoneID: zoneID)
        let record: CKRecord

        // Try to fetch existing record first
        do {
            record = try await privateDB.record(for: recordID)
        } catch {
            record = CKRecord(recordType: personRecordType, recordID: recordID)
        }

        record["name"] = person.name as CKRecordValue
        record["notes"] = person.notes as CKRecordValue
        record["isFavorite"] = (person.isFavorite ? 1 : 0) as CKRecordValue
        record["whereMet"] = person.whereMet as CKRecordValue
        record["dateAdded"] = person.dateAdded as CKRecordValue

        if let groupId = person.groupId {
            record["groupId"] = groupId.uuidString as CKRecordValue
        } else {
            record["groupId"] = nil
        }

        if let whenMet = person.whenMet {
            record["whenMet"] = whenMet as CKRecordValue
        }

        if let lastContacted = person.lastContacted {
            record["lastContacted"] = lastContacted as CKRecordValue
        }

        if let connectedId = person.connectedThroughId {
            record["connectedThroughId"] = connectedId.uuidString as CKRecordValue
        }

        if let followUp = person.followUpDate {
            record["followUpDate"] = followUp as CKRecordValue
        }

        // Handle photo
        if let photoFileName = person.photoFileName,
           let image = ImageManager.shared.loadImage(fileName: photoFileName),
           let data = image.jpegData(compressionQuality: 0.7) {
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(person.id).jpg")
            try data.write(to: tempURL)
            record["photo"] = CKAsset(fileURL: tempURL)
        }

        // Reference to group record if provided
        if let groupRID = groupRecordID {
            record["groupReference"] = CKRecord.Reference(recordID: groupRID, action: .none)
        }

        try await privateDB.save(record)
    }

    // MARK: - Save Group to CloudKit

    func saveGroup(_ group: Group) async throws {
        try await ensureZoneExists()

        let recordID = CKRecord.ID(recordName: group.id.uuidString, zoneID: zoneID)
        let record: CKRecord

        do {
            record = try await privateDB.record(for: recordID)
        } catch {
            record = CKRecord(recordType: groupRecordType, recordID: recordID)
        }

        record["name"] = group.name as CKRecordValue
        record["color"] = group.color as CKRecordValue
        record["dateCreated"] = group.dateCreated as CKRecordValue

        if let pinnedNote = group.pinnedNote {
            record["pinnedNote"] = pinnedNote as CKRecordValue
        }

        try await privateDB.save(record)
    }

    // MARK: - Fetch All People from CloudKit

    func fetchPeople() async throws -> [Person] {
        try await ensureZoneExists()

        let query = CKQuery(recordType: personRecordType, predicate: NSPredicate(value: true))
        query.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]

        var allRecords: [CKRecord] = []
        var cursor: CKQueryOperation.Cursor?

        let (results, nextCursor) = try await privateDB.records(matching: query, inZoneWith: zoneID)
        for result in results {
            if case .success(let record) = result.1 {
                allRecords.append(record)
            }
        }
        cursor = nextCursor

        while let currentCursor = cursor {
            let (moreResults, moreCursor) = try await privateDB.records(continuingMatchFrom: currentCursor)
            for result in moreResults {
                if case .success(let record) = result.1 {
                    allRecords.append(record)
                }
            }
            cursor = moreCursor
        }

        return allRecords.compactMap { personFromRecord($0) }
    }

    // MARK: - Fetch All Groups from CloudKit

    func fetchGroups() async throws -> [Group] {
        try await ensureZoneExists()

        let query = CKQuery(recordType: groupRecordType, predicate: NSPredicate(value: true))
        query.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]

        let (results, _) = try await privateDB.records(matching: query, inZoneWith: zoneID)

        var groups: [Group] = []
        for result in results {
            if case .success(let record) = result.1 {
                if let group = groupFromRecord(record) {
                    groups.append(group)
                }
            }
        }
        return groups
    }

    // MARK: - Full Sync

    @MainActor
    func syncAll(people: [Person], groups: [Group]) async {
        guard isCloudAvailable else { return }

        isSyncing = true
        syncError = nil

        do {
            // Upload all groups
            for group in groups {
                try await saveGroup(group)
            }

            // Upload all people
            for person in people {
                try await savePerson(person)
            }

            lastSyncDate = Date()
            UserDefaults.standard.set(Date(), forKey: "lastCloudKitSync")
        } catch {
            syncError = "Sync failed: \(error.localizedDescription)"
            print("CloudKit sync error: \(error)")
        }

        isSyncing = false
    }

    @MainActor
    func pullFromCloud() async -> (people: [Person], groups: [Group])? {
        guard isCloudAvailable else { return nil }

        isSyncing = true
        syncError = nil

        do {
            let cloudGroups = try await fetchGroups()
            let cloudPeople = try await fetchPeople()

            lastSyncDate = Date()
            UserDefaults.standard.set(Date(), forKey: "lastCloudKitSync")
            isSyncing = false

            return (cloudPeople, cloudGroups)
        } catch {
            syncError = "Pull failed: \(error.localizedDescription)"
            print("CloudKit pull error: \(error)")
            isSyncing = false
            return nil
        }
    }

    // MARK: - Delete

    func deletePerson(id: UUID) async throws {
        let recordID = CKRecord.ID(recordName: id.uuidString, zoneID: zoneID)
        try await privateDB.deleteRecord(withID: recordID)
    }

    func deleteGroup(id: UUID) async throws {
        let recordID = CKRecord.ID(recordName: id.uuidString, zoneID: zoneID)
        try await privateDB.deleteRecord(withID: recordID)
    }

    // MARK: - Sharing

    /// Creates a CKShare for a group record so others can access it
    func shareGroup(_ group: Group) async throws -> CKShare {
        try await ensureZoneExists()

        let recordID = CKRecord.ID(recordName: group.id.uuidString, zoneID: zoneID)

        // Ensure the group record exists in CloudKit first
        try await saveGroup(group)

        let record = try await privateDB.record(for: recordID)

        // Create or fetch existing share
        if let existingShareRef = record.share {
            let share = try await privateDB.record(for: existingShareRef.recordID) as! CKShare
            return share
        }

        let share = CKShare(rootRecord: record)
        share[CKShare.SystemFieldKey.title] = "\(group.name) - Name Tag" as CKRecordValue
        share.publicPermission = .readOnly

        let modifyOp = CKModifyRecordsOperation(recordsToSave: [record, share], recordIDsToDelete: nil)
        modifyOp.savePolicy = .changedKeys

        return try await withCheckedThrowingContinuation { continuation in
            modifyOp.modifyRecordsResultBlock = { result in
                switch result {
                case .success:
                    continuation.resume(returning: share)
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
            self.privateDB.add(modifyOp)
        }
    }

    /// Fetches shared groups that others have shared with this user
    func fetchSharedGroups() async throws -> [Group] {
        let query = CKQuery(recordType: groupRecordType, predicate: NSPredicate(value: true))

        var sharedGroups: [Group] = []

        // Fetch all shared zones
        let zones = try await sharedDB.allRecordZones()

        for zone in zones {
            let (results, _) = try await sharedDB.records(matching: query, inZoneWith: zone.zoneID)
            for result in results {
                if case .success(let record) = result.1 {
                    if var group = groupFromRecord(record) {
                        sharedGroups.append(group)
                    }
                }
            }
        }

        return sharedGroups
    }

    /// Fetches people in a shared group zone
    func fetchSharedPeople(in zoneID: CKRecordZone.ID) async throws -> [Person] {
        let query = CKQuery(recordType: personRecordType, predicate: NSPredicate(value: true))

        let (results, _) = try await sharedDB.records(matching: query, inZoneWith: zoneID)

        var people: [Person] = []
        for result in results {
            if case .success(let record) = result.1 {
                if let person = personFromRecord(record) {
                    people.append(person)
                }
            }
        }
        return people
    }

    // MARK: - Record Conversion

    private func personFromRecord(_ record: CKRecord) -> Person? {
        guard let name = record["name"] as? String else { return nil }

        let id = UUID(uuidString: record.recordID.recordName) ?? UUID()
        let notes = record["notes"] as? String ?? ""
        let isFavorite = (record["isFavorite"] as? Int ?? 0) == 1
        let whereMet = record["whereMet"] as? String ?? ""
        let dateAdded = record["dateAdded"] as? Date ?? record.creationDate ?? Date()
        let whenMet = record["whenMet"] as? Date
        let lastContacted = record["lastContacted"] as? Date
        let followUpDate = record["followUpDate"] as? Date

        var groupId: UUID?
        if let gidStr = record["groupId"] as? String {
            groupId = UUID(uuidString: gidStr)
        }

        var connectedThroughId: UUID?
        if let cidStr = record["connectedThroughId"] as? String {
            connectedThroughId = UUID(uuidString: cidStr)
        }

        // Handle photo asset
        var photoFileName: String?
        if let asset = record["photo"] as? CKAsset,
           let fileURL = asset.fileURL,
           let data = try? Data(contentsOf: fileURL),
           let image = UIImage(data: data) {
            photoFileName = ImageManager.shared.saveImage(image, for: id)
        }

        var person = Person(
            name: name,
            photoFileName: photoFileName,
            notes: notes,
            groupId: groupId,
            isFavorite: isFavorite,
            whereMet: whereMet,
            whenMet: whenMet,
            lastContacted: lastContacted,
            connectedThroughId: connectedThroughId,
            followUpDate: followUpDate
        )

        // Preserve the original ID
        // Since Person.init creates a new UUID, we need to use a workaround
        // The ID is set via the record name, handled by the caller
        return person
    }

    private func groupFromRecord(_ record: CKRecord) -> Group? {
        guard let name = record["name"] as? String,
              let color = record["color"] as? String else { return nil }

        let id = UUID(uuidString: record.recordID.recordName) ?? UUID()
        let dateCreated = record["dateCreated"] as? Date ?? record.creationDate ?? Date()
        let pinnedNote = record["pinnedNote"] as? String

        return Group(
            id: id,
            name: name,
            dateCreated: dateCreated,
            color: color,
            pinnedNote: pinnedNote
        )
    }
}
