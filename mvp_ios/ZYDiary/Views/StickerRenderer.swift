import SwiftUI

/// F1 贴纸渲染器：6 款模板（PRD F1），端内确定性渲染（03 §4.1 M1——刻意不引入模型）
struct StickerStyle {
    let label: String
    let borderWidth: CGFloat
    let borderColor: Color
    let background: Color
    let cornerRadius: CGFloat
}

enum StickerCatalog {
    /// 与 PRD F1 的 6 款一一对应；商店素材与评测截图均以此为准
    static let all: [StickerStyle] = [
        .init(label: "圆角白边",   borderWidth: 4, borderColor: .white,                    background: Color(red: 1, green: 0.94, blue: 0.96), cornerRadius: 18),
        .init(label: "圆角白边·粉", borderWidth: 4, borderColor: Color(red: 1, green: 0.92, blue: 0.95), background: Color(red: 1, green: 0.89, blue: 0.93), cornerRadius: 18),
        .init(label: "爪印描边",   borderWidth: 5, borderColor: .brown,                    background: Color(red: 0.99, green: 0.95, blue: 0.88), cornerRadius: 14),
        .init(label: "爪印描边·蓝", borderWidth: 5, borderColor: Color(red: 0.35, green: 0.56, blue: 0.85), background: Color(red: 0.89, green: 0.94, blue: 1), cornerRadius: 14),
        .init(label: "胶带风",     borderWidth: 8, borderColor: Color(red: 1, green: 0.85, blue: 0.55), background: Color(red: 1, green: 0.97, blue: 0.9), cornerRadius: 4),
        .init(label: "渐变底",     borderWidth: 3, borderColor: .white,                    background: Color(red: 0.98, green: 0.85, blue: 0.92), cornerRadius: 22)
    ]
    static func style(at index: Int) -> StickerStyle { all[max(0, min(index, all.count - 1))] }
}

/// 应用方式：StickerView(style: catalog[i]) { 照片/emoji 内容 }
struct StickerView<Content: View>: View {
    let style: StickerStyle
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .frame(maxWidth: .infinity)
            .background(style.background, in: RoundedRectangle(cornerRadius: style.cornerRadius))
            .overlay(RoundedRectangle(cornerRadius: style.cornerRadius)
                .stroke(style.borderColor, lineWidth: style.borderWidth))
            .shadow(color: .black.opacity(0.15), radius: 3, y: 1)
    }
}
