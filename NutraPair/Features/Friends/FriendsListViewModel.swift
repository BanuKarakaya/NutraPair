import Foundation

final class FriendsListViewModel {
    private(set) var snapshot: FriendsSnapshot = FriendsSnapshot(friends: [], incoming: [], outgoing: [])

    var onChange: (() -> Void)?
    var onError: ((Error) -> Void)?
    var onSendResult: ((SendFriendRequestResult) -> Void)?

    func load() {
        Task {
            do {
                let snap = try await FriendshipService.shared.fetchSnapshot()
                await MainActor.run {
                    self.snapshot = snap
                    self.onChange?()
                }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }

    func sendRequest(code: String) {
        Task {
            do {
                let result = try await FriendshipService.shared.sendRequest(toFriendCode: code)
                await MainActor.run {
                    self.onSendResult?(result)
                    if result == .sent { self.load() }
                }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }

    func accept(_ userId: UUID) {
        Task {
            do {
                try await FriendshipService.shared.acceptRequest(otherUserId: userId)
                load()
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }

    func remove(_ userId: UUID) {
        Task {
            do {
                try await FriendshipService.shared.cancelOrReject(otherUserId: userId)
                load()
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }
}
