import SwiftUI
import SwiftData

/// F4 照护四分区（疫苗/驱虫/就医/支出）+ 快速录入 + 周期提醒排程
struct CareView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Record.date, order: .reverse) private var records: [Record]
    @Query private var pets: [Pet]

    @State private var filter: String?
    @State private var type = "vaccine"
    @State private var note = ""
    @State private var amountText = ""

    private let types = [("vaccine", "疫苗"), ("deworm", "驱虫"), ("vet", "就医"), ("expense", "支出")]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("健康备忘 · 四分区").font(.footnote).foregroundStyle(.secondary)
                    chips
                    quickForm
                    ForEach(filtered) { r in row(r) }
                }.padding(.horizontal, 16)
            }
            .navigationTitle("照护")
            .background(Color(red: 1, green: 0.976, blue: 0.957))
        }
    }

    private var filtered: [Record] { records.filter { $0.type != "photo" && (filter == nil || $0.type == filter) } }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("全部", key: nil)
                ForEach(types, id: \.0) { t in chip(t.1, key: t.0) }
            }
        }
    }
    private func chip(_ label: String, key: String?) -> some View {
        Button { filter = key } label: {
            Text(label).font(.subheadline).padding(.horizontal, 12).padding(.vertical, 7)
                .background((filter == key ? .pink.opacity(0.18) : .white), in: Capsule())
        }.foregroundStyle(filter == key ? .pink : .secondary)
    }

    private var quickForm: some View {
        VStack(spacing: 8) {
            Picker("类型", selection: $type) { ForEach(types, id: \.0) { Text($0.1).tag($0.0) } }
                .pickerStyle(.segmented)
            TextField("备注（如：猫三联加强针）", text: $note)
                .padding(10).background(.white, in: RoundedRectangle(cornerRadius: 10))
            if type == "expense" {
                TextField("金额（选填）", text: $amountText).keyboardType(.decimalPad)
                    .padding(10).background(.white, in: RoundedRectangle(cornerRadius: 10))
            }
            Button { addCare() } label: {
                Text("＋ 记一条（并排程下次提醒）").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(.pink)
        }.padding(12).background(.white, in: RoundedRectangle(cornerRadius: 16))
    }

    private func row(_ r: Record) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(r.note.isEmpty ? typeLabel(r.type) : r.note).font(.subheadline)
                Text(r.date.formatted(date: .abbreviated, time: .omitted)).font(.caption2).foregroundStyle(.tertiary)
            }
            Spacer()
            if let a = r.amount { Text("¥\(a)").font(.caption).foregroundStyle(.secondary) }
        }.padding(12).background(.white, in: RoundedRectangle(cornerRadius: 14))
    }

    private func addCare() {
        let pet = pets.first
        // TODO(骨架占位): 正式版用 Pet.persistentModelID / 关系建立 pet ↔ record，UUID 临时替代
        let r = Record(petId: UUID(), type: type, note: note,
                       amount: Double(amountText).map { $0 })
        ctx.insert(r)
        // M7：按 K1 同源默认周期建议下次到期并排程两段式提醒 [待复核]
        if type == "vaccine" || type == "deworm", let cycle = RemindersService.defaultCycleDays[type] {
            let next = Calendar.current.date(byAdding: .day, value: cycle, to: Date()) ?? Date()
            Task { await RemindersService.schedule(petName: pet?.name ?? "毛毛", typeName: type == "vaccine" ? "疫苗" : "驱虫", nextDate: next) }
        }
        note = ""; amountText = ""
    }
    private func typeLabel(_ t: String) -> String {
        ["vaccine": "疫苗", "deworm": "驱虫", "vet": "就医", "expense": "支出"][t] ?? t
    }
}
