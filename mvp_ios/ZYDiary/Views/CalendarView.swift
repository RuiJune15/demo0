import SwiftUI
import SwiftData

/// F3 日历贴纸视图：月历格 + 逐日时间线 + 空状态引导
struct CalendarView: View {
    @Query(sort: \Record.date) private var records: [Record]
    @State private var selectedDay: Int = Calendar.current.component(.day, from: Date())

    private let cal = Calendar.current
    private var monthDays: Int { cal.range(of: .day, in: .month, for: Date())?.count ?? 30 }
    /// 2026-12-01 为周二：偏移 1（周一为首列）；正式版改为动态计算
    private var leadingBlanks: Int { 1 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    dueCard
                    monthGrid
                    timeline
                }
                .padding(.horizontal, 16)
            }
            .navigationTitle("爪印日记")
            .background(Color(red: 1, green: 0.976, blue: 0.957))
        }
    }

    private var dueCard: some View {
        HStack(spacing: 8) {
            Text("🐾").font(.title3)
            Text("疫苗/驱虫到期提醒会出现在这里（F4 到期卡）").font(.footnote).foregroundStyle(.brown)
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
    }

    private var monthGrid: some View {
        VStack(spacing: 4) {
            Text("2026年12月").font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 4) {
                ForEach(["一","二","三","四","五","六","日"], id: \.self) { Text($0).font(.caption2).foregroundStyle(.tertiary) }
                ForEach(0..<leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 44) }
                ForEach(1...monthDays, id: \.self) { day in
                    let has = stickers(on: day)
                    ZStack {
                        if day == selectedDay { RoundedRectangle(cornerRadius: 12).stroke(.pink, lineWidth: 2) }
                        if let s = has.first {
                            Text(s.photoData == nil ? "🐾" : "🐾")
                                .font(.title3).frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(.pink.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                        } else { Text("\(day)").font(.caption) }
                    }
                    .frame(height: 44)
                    .onTapGesture { selectedDay = day }
                }
            }
        }
        .padding(12).background(.white, in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder private var timeline: some View {
        let list = recordsFor(day: selectedDay)
        if list.isEmpty {
            VStack(spacing: 6) {
                Text("这一天还没有记录").foregroundStyle(.tertiary).font(.footnote)
                Text("点下方 ＋ 拍下毛毛的今天 🐾").foregroundStyle(.tertiary).font(.footnote)
            }.frame(maxWidth: .infinity).padding(.vertical, 26)
        } else {
            ForEach(list) { r in
                HStack(spacing: 12) {
                    StickerView(style: StickerCatalog.style(at: r.stickerTemplate)) {
                        Text("🐾").font(.title2).frame(width: 44, height: 44)
                    }.frame(width: 56)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(r.note.isEmpty ? "（无配文）" : r.note).font(.subheadline)
                        HStack(spacing: 4) {
                            Text(typeLabel(r.type)).font(.caption2)
                            if r.aiCopyUsed { Text("AI 生成").font(.caption2).padding(.horizontal, 5).background(.purple.opacity(0.12), in: Capsule()) }
                        }.foregroundStyle(.tertiary)
                    }
                }.padding(12).background(.white, in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    // MARK: - Helpers
    private func sameDay(_ d: Date, day: Int) -> Bool { cal.component(.day, from: d) == day }
    private func stickers(on day: Int) -> [Record] { records.filter { $0.type == "photo" && sameDay($0.date, day: day) } }
    private func recordsFor(day: Int) -> [Record] { records.filter { sameDay($0.date, day: day) } }
    private func typeLabel(_ t: String) -> String {
        ["photo": "贴纸日记", "vaccine": "疫苗", "deworm": "驱虫", "vet": "就医", "expense": "支出"][t] ?? t
    }
}
