import Foundation

struct Friendship: Codable, Equatable {
    let userAId: UUID
    let userBId: UUID
    let requesterId: UUID
    let status: Status
    let requestedAt: String
    let acceptedAt: String?

    enum Status: String, Codable { case pending, accepted }

    enum CodingKeys: String, CodingKey {
        case userAId = "user_a_id"
        case userBId = "user_b_id"
        case requesterId = "requester_id"
        case status
        case requestedAt = "requested_at"
        case acceptedAt = "accepted_at"
    }

    func otherParty(relativeTo userId: UUID) -> UUID {
        userAId == userId ? userBId : userAId
    }

    /// Returns (lower, higher) UUIDs so callers can build canonical (user_a_id, user_b_id) pairs.
    static func canonicalPair(_ a: UUID, _ b: UUID) -> (lower: UUID, higher: UUID) {
        a.uuidString < b.uuidString ? (a, b) : (b, a)
    }
}
