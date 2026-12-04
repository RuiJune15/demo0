import SwiftUI
import SwiftData
import PhotosUI

/// F1/F2 保存页：PhotosPicker 实拍/相册导入 + 贴纸渲染器 + AI 文案区（换一条≤3 / 自己写 / 不用文案），保存动作永远属于人。
struct SaveSheetView: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @Query private var pets: [Pet]
    @AppStorage("aiCopyEnabled") private var aiEnabled = true

    @State private var pickerItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var copyText = ""
    @State private var note = ""
    @State private var loading = false
    @State private var swapCount = 0
    @State private var aiBadge = false
    @State private var template = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("今日照片") {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        photoPreview.frame(height: 170)
                    }
                    .onChange(of: pickerItem) { _, item in
                        guard let item else { return }
                        Task {
                            // 压缩约束（非功能需求：照片长边 ≤2048px）在导入时执行
                            if let data = try? await item.loadTransferable(type: Data.self) {
                                photoData = downsized(data)
                            }
                        }
                    }
                    if photoData != nil {
                        Button("清除照片", role: .destructive) { photoData = nil; pickerItem = nil }
                            .font(.footnote)
                    }
                }
                Section("贴纸模板（PRD F1 · 6 款）") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(0..<StickerCatalog.all.count, id: \.self) { i in
                                Button { template = i } label: {
                                    Text(StickerCatalog.style(at: i).label).font(.footnote)
                                        .padding(.horizontal, 10).padding(.vertical, 7)
                                        .background(template == i ? .pink.opacity(0.18) : .white, in: Capsule())
                                }.foregroundStyle(template == i ? .pink : .secondary)
                            }
                        }
                    }
                }
                Section("配文（PRD F2 · AI 生成，可改可关）") {
                    if loading { ProgressView("生成中…（>5s 自动换模板兜底）") }
                    else if !aiEnabled {
                        TextField("写点什么…", text: $note)
                    } else {
                        Text(copyText.isEmpty ? " " : copyText).font(.subheadline)
                        if aiBadge { Label("AI 生成", systemImage: "wand.and.stars").font(.caption2).foregroundStyle(.purple) }
                        HStack(spacing: 8) {
                            Button("🔄 换一条（剩 \(3 - swapCount) 次）") { Task { await refreshCopy(force: true) } }
                                .disabled(swapCount >= 3)
                            Button("✏️ 自己写") { copyText = ""; aiBadge = false }
                            Button("🚫 不用文案") { copyText = ""; aiBadge = false }
                        }.buttonStyle(.bordered)
                    }
                }
                Button { save() } label: { Text("保存到今天").frame(maxWidth: .infinity).bold() }
                    .buttonStyle(.borderedProminent).tint(.pink)
            }
            .navigationTitle("新的一条日记")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } } }
            .task { await refreshCopy(force: false) }
        }
    }

    @ViewBuilder private var photoPreview: some View {
        ZStack {
            if let data = photoData, let image = UIImage(data: data) {
                StickerView(style: StickerCatalog.style(at: template)) {
                    Image(uiImage: image).resizable().scaledToFill().frame(height: 150).clipped()
                }
            } else {
                RoundedRectangle(cornerRadius: 18).fill(.pink.opacity(0.12))
                VStack(spacing: 6) {
                    Image(systemName: "camera").font(.system(size: 34))
                    Text("拍照 / 从相册选择").font(.footnote)
                }
            }
        }
    }

    /// 压缩：JPEG 0.7 + 最长边 ≤2048（非功能需求，成本控制核心）
    private func downsized(_ data: Data) -> Data {
        guard let image = UIImage(data: data) else { return data }
        let maxSide: CGFloat = 2048
        let longest = max(image.size.width, image.size.height)
        guard longest > maxSide, let resized = image.resized(toMaxSide: maxSide), let out = resized.jpegData(compressionQuality: 0.7) else {
            return image.jpegData(compressionQuality: 0.7) ?? data
        }
        return out
    }

    /// AI 文案获取：开关关闭 → 直接手写框（F2）；失败 → 网关内部静默降级 K3 模板（兜底 F1，界面无差异）
    private func refreshCopy(force: Bool) async {
        guard aiEnabled else { return }
        if force { swapCount += 1 }
        loading = true; defer { loading = false }
        let pet = pets.first
        let outcome = await LLMGateway.shared.generateCopy(petName: pet?.name ?? "毛毛",
                                                           petType: pet?.species ?? "cat", scene: "")
        switch outcome {
        case .success(let r, _): copyText = r.copy; aiBadge = true
        case .fallback(let s): copyText = s; aiBadge = false   // 模板文案不标 AI（合规：非生成内容）
        }
    }

    private func save() {
        let pet = pets.first
        // TODO(骨架占位): 正式版用 Pet.persistentModelID / 关系建立 pet ↔ record，UUID 临时替代
        let r = Record(petId: UUID(), type: "photo", note: note.isEmpty ? copyText : note,
                       photoData: photoData, stickerTemplate: template,
                       aiCopyUsed: aiBadge && !copyText.isEmpty)
        ctx.insert(r)
        dismiss()
    }
}

extension UIImage {
    /// 等比缩放到最长边 ≤ maxSide
    func resized(toMaxSide maxSide: CGFloat) -> UIImage? {
        let longest = max(size.width, size.height)
        guard longest > 0 else { return nil }
        let scale = maxSide / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        UIGraphicsBeginImageContextWithOptions(newSize, true, 1)
        defer { UIGraphicsEndImageContext() }
        draw(in: CGRect(origin: .zero, size: newSize))
        return UIGraphicsGetImageFromCurrentImageContext()
    }
}
