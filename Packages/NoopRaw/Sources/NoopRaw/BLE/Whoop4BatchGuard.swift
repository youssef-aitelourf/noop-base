import Foundation

/// A batch received with damaged packets is not acknowledged: the strap sends it again. After two tries
/// it is accepted as it is, or the strap would never free its memory.
public struct Whoop4BatchGuard: Sendable, Equatable {
    static let maxHolds = 2
    private var cursor: UInt32?
    private var holds = 0

    public init() {}

    public mutating func shouldHold(damaged: Bool, cursor: UInt32) -> Bool {
        guard damaged else {
            self = Whoop4BatchGuard()
            return false
        }
        if cursor != self.cursor {
            self.cursor = cursor
            holds = 0
        }
        guard holds < Self.maxHolds else { return false }
        holds += 1
        return true
    }
}
