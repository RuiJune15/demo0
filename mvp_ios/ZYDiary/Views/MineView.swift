import SwiftUI

/// F6 我的：档案入口 / AI 开关（AppStorage）/ 通知 / 订阅占位 / 合规说明
struct MineView: View {
    @AppStorage("aiCopyEnabled") private var aiEnabled = true

    var body: some View {
        NavigationStack {
            List {
                Section("宠物") { Label("毛毛 · 英短 · 2岁", systemImage: "cat") }
                Section("AI") {
                    Toggle(isOn: $aiEnabled) { Label("AI 生成配文（关闭后保存页直接手写）", systemImage: "wand.and.stars") }
                    Label("AI 生成内容说明与隐私承诺", systemImage: "doc.text")
                }
                Section("通知") { Label("到期提醒设置", systemImage: "bell") }
                Section("商业") { Label("订阅（V1.1 上线）", systemImage: "diamond") }
                Section("关于") {
                    Label("隐私政策", systemImage: "hand.raised")
                    Label("意见反馈", systemImage: "envelope")
                }
            }
            .navigationTitle("我的")
        }
    }
}
