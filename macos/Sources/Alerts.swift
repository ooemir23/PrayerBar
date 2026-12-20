import Foundation

/// Per prayer alert settings, same fields and defaults as the Windows app.
struct Rule: Codable, Equatable {
    var atTime = true
    var preMinutes = 15
    var playSound = true

    /// Sunrise is not a call to prayer, so it starts silent.
    static func defaults(preMinutes: Int = 15) -> [Rule] {
        (0..<6).map { Rule(preMinutes: preMinutes, playSound: $0 != 1) }
    }
}

struct SoundChoices: Equatable {
    var entry = "adhan_short"
    /// "same" uses `entry`.
    var fajr = "same"
    var pre = "chime"
}

struct Alert: Equatable {
    let title: String
    /// nil when the prayer's sound is switched off.
    let sound: String?
    /// Set on reminders: the prayer that is coming.
    var reminderFor: Prayer? = nil
}

extension Schedule {
    /// True while the next prayer is inside its reminder window.
    func isReminding(at now: Date, rules: [Rule]) -> Bool {
        let next = state(at: now).next
        return next.date.timeIntervalSince(now) <= Double(rules[next.index].preMinutes) * 60
    }

    /// Alerts that became due in (after, upTo]. Reminders come first, so an at-time sound wins a tie.
    func alerts(after: Date, upTo: Date, rules: [Rule], sounds: SoundChoices) -> [Alert] {
        var early: [Alert] = [], onTime: [Alert] = []
        for p in day(0, from: upTo) + day(1, from: upTo) {
            let rule = rules[p.index]
            let reminder = p.date.addingTimeInterval(-Double(rule.preMinutes) * 60)
            if rule.preMinutes > 0 && reminder > after && reminder <= upTo {
                early.append(Alert(title: PBCore.reminderTitle(p.index, minutes: Int32(rule.preMinutes), language: currentLanguage),
                                   sound: rule.playSound ? sounds.pre : nil, reminderFor: p))
            }
            if rule.atTime && p.date > after && p.date <= upTo {
                var sound = p.index == 0 && sounds.fajr != "same" ? sounds.fajr : sounds.entry
                // No adhan at sunrise: the reminder sound is used instead.
                if p.index == 1 { sound = sounds.pre }
                onTime.append(Alert(title: PBCore.atTimeTitle(p.index, language: currentLanguage), sound: rule.playSound ? sound : nil))
            }
        }
        return early + onTime
    }
}
