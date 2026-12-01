import Cocoa

// MARK: - One component per position

/// A place on screen. Each component (Chrome profiles, agents) takes one or more,
/// and a place used by one shown component cannot be picked by another.
enum Slot: Hashable {
    case leftEdge, rightEdge, leftOfNotch, rightOfNotch, topLeft, topRight, bottomLeft, bottomRight
}

enum Component: CaseIterable {
    case profiles, agents

    var title: String {
        switch self {
        case .profiles: return tr("Chrome profiles", "Chrome profile")
        case .agents: return tr("Agents", "Agent")
        }
    }

    var shown: Bool {
        switch self {
        case .profiles: return AgentsController.shared.profilesShown
        case .agents: return AgentsController.enabled
        }
    }

    var choiceCount: Int {
        switch self {
        case .profiles: return Position.allCases.count
        case .agents: return AgentPosition.allCases.count
        }
    }

    var currentChoice: Int {
        switch self {
        case .profiles: return Position.allCases.firstIndex(of: .current) ?? 0
        case .agents: return AgentPosition.allCases.firstIndex(of: .current) ?? 0
        }
    }

    func choiceTitle(_ index: Int) -> String {
        switch self {
        case .profiles: return Position.allCases[index].title
        case .agents: return AgentPosition.allCases[index].title
        }
    }

    func slots(ofChoice index: Int) -> Set<Slot> {
        switch self {
        case .profiles:
            switch Position.allCases[index] {
            case .left: return [.leftEdge]
            case .right: return [.rightEdge]
            case .notch: return [.leftOfNotch, .rightOfNotch]
            case .leftOfNotch: return [.leftOfNotch]
            case .rightOfNotch: return [.rightOfNotch]
            case .bottomLeft: return [.bottomLeft]
            case .bottomRight: return [.bottomRight]
            }
        case .agents:
            switch AgentPosition.allCases[index] {
            case .bottomRight: return [.bottomRight]
            case .bottomLeft: return [.bottomLeft]
            case .topRight: return [.topRight]
            case .topLeft: return [.topLeft]
            case .leftOfNotch: return [.leftOfNotch]
            case .rightOfNotch: return [.rightOfNotch]
            case .rightEdge: return [.rightEdge]
            case .leftEdge: return [.leftEdge]
            }
        }
    }

    func choose(_ index: Int) {
        switch self {
        case .profiles: UserDefaults.standard.set(Position.allCases[index].rawValue, forKey: "position")
        case .agents: UserDefaults.standard.set(AgentPosition.allCases[index].rawValue, forKey: AgentPosition.key)
        }
    }

    /// The other shown component already using a place this choice needs, if any.
    func owner(ofChoice index: Int) -> Component? {
        let wanted = slots(ofChoice: index)
        return Component.allCases.first { other in
            other != self && other.shown && !other.slots(ofChoice: other.currentChoice).isDisjoint(with: wanted)
        }
    }

    /// When this component is shown on a place another one uses, moves it to the first free place.
    /// Returns true when it moved.
    @discardableResult
    func moveIfTaken() -> Bool {
        guard shown, owner(ofChoice: currentChoice) != nil,
              let free = (0..<choiceCount).first(where: { owner(ofChoice: $0) == nil }) else { return false }
        log("positions: \(self) moved to \(choiceTitle(free)), its place was taken")
        choose(free)
        return true
    }
}
