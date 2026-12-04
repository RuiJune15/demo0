import UserNotifications

/// M7 提醒排程（规则引擎，刻意不用 AI）：两段式本地通知（提前 3 天 + 当天），PRD F4。
/// 周期默认值与 K1 知识库同源，[待验证] 兽医资料复核。
enum RemindersService {
    static let defaultCycleDays: [String: Int] = ["vaccine": 365, "deworm": 90]   // K1 同源

    /// 建档/录入后请求通知授权（PRD F0：保存首条记录后引导开启）
    static func requestAuth() async -> Bool {
        (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// 排程下次到期提醒：date 为下次到期日；返回是否至少排程一条
    @discardableResult
    static func schedule(petName: String, typeName: String, nextDate: Date) async -> Bool {
        guard await requestAuth() else { return false }
        let center = UNUserNotificationCenter.current()
        let cal = Calendar.current
        var scheduled = false
        for (offset, suffix, body) in [(-3, "pre", "3 天后到期"), (0, "due", "今天到期")] {
            guard let fire = cal.date(byAdding: .day, value: offset, to: nextDate),
                  fire > Date() else { continue }
            let content = UNMutableNotificationContent()
            content.title = "🐾 \(petName) 的\(typeName)\(body)"
            content.body = "打开爪印日记补一条记录，闭环打卡 ✓"
            let comps = cal.dateComponents([.year, .month, .day, .hour], from: fire, hour: 9)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let id = "care.\(petName).\(typeName).\(suffix).\(Int(nextDate.timeIntervalSince1970))"
            try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            scheduled = true
        }
        return scheduled
    }
}
