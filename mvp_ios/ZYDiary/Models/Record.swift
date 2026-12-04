import Foundation
import SwiftData

/// 结构化记录模型 —— 逐字段对应 03 文档 §3.2（所有 AI 模块只允许消费这些字段）
/// type: "photo" | "vaccine" | "deworm" | "vet" | "expense"（PRD F1/F4 四分区 + 贴纸日记）
@Model
final class Record {
    var petId: UUID
    var type: String
    var date: Date
    var note: String
    var amount: Double?
    var tags: [String]
    @Attribute(.externalStorage) var photoData: Data?
    var stickerTemplate: Int    // F1 贴纸模板序号（StickerCatalog.all 下标）
    var aiCopyUsed: Bool       // 合规：该条记录的文案是否 AI 生成
    var createdAt: Date
    var updatedAt: Date

    init(petId: UUID, type: String, date: Date = Date(), note: String = "",
         amount: Double? = nil, tags: [String] = [], photoData: Data? = nil,
         stickerTemplate: Int = 0, aiCopyUsed: Bool = false) {
        self.petId = petId
        self.type = type
        self.date = date
        self.note = note
        self.amount = amount
        self.tags = tags
        self.photoData = photoData
        self.stickerTemplate = stickerTemplate
        self.aiCopyUsed = aiCopyUsed
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
