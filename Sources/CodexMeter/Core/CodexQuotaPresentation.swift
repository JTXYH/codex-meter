import Foundation

enum CodexQuotaPresentation: Equatable {
    case subscription
    case exhausted
    case reserve(CreditBalance)
    case usingCredits(ActiveCredits)

    struct ActiveCredits: Equatable {
        let balance: CreditBalance
        let limitingWindow: RateLimitWindow
        let resetsAt: Date?
        let remainingWeekly: RateLimitWindow?
        let bothExhausted: Bool
    }

    init?(snapshot: CodexUsageSnapshot?) {
        guard let snapshot, let primary = snapshot.quotaCardPrimaryWindow else { return nil }
        let weekly = snapshot.quotaCardSecondaryWindow
        let exhausted = [primary, weekly].compactMap { $0 }.filter { $0.remainingPercent <= 0 }
        let balance = snapshot.creditsBalance
        let usable = switch balance {
        case .unlimited: true
        case .amount(let amount): amount > 0 && MeterFormatters.credits(balance) != "$0.00"
        case .unavailable: false
        }
        // The weekly window, when present, follows the shorter primary window.
        if let limiting = exhausted.last {
            self = usable ? .usingCredits(ActiveCredits(
                balance: balance, limitingWindow: limiting,
                resetsAt: exhausted.compactMap(\.resetsAt).max(),
                remainingWeekly: weekly.flatMap { $0.remainingPercent > 0 ? $0 : nil },
                bothExhausted: exhausted.count == 2
            )) : .exhausted
        } else {
            self = usable ? .reserve(balance) : .subscription
        }
    }

    var active: ActiveCredits? {
        if case .usingCredits(let credits) = self { return credits }
        return nil
    }
}
