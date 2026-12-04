# 爪印日记 · MVP iOS 工程骨架（v0.1 源码级）

> ⚠️ **诚实声明**：本骨架在 Windows 环境编写，**未经 Xcode 编译验证**。目标环境：Xcode 15+ / iOS 17+（SwiftData 要求）。打开后如遇编译错误属预期，按 Xcode 提示修复即可——骨架的价值在于把 PRD 的结构、数据模型与 AI 网关约定落成代码。

## 无 Mac 编译方案（三选一，推荐 ①）

| 方案 | 成本 | 说明 |
|---|---|---|
| **① GitHub Actions 云端编译（推荐）** | 免费额度覆盖 | 仓库已内置 `.github/workflows/ios-build.yml`：推送 `mvp_ios/**` 即在 macOS runner 上自动 `xcodegen generate` + `xcodebuild` 编译。私有库免费额度按 macOS 10 倍分钟计，验证编译足够 |
| ② Codemagic / 云 Mac | 免费额度或按量 | Codemagic 每月 500 分钟免费（支持原生 iOS）；MacinCloud / 阿里云·腾讯云 macOS 云主机按小时租，适合需要交互式 Xcode 调试时 |
| ③ 借用一次性 Mac | 零成本 | 找有 Mac 的朋友做一次环境配置 + 首次编译，后续回归交给方案 ① |

**完整无 Mac 链路**（编译 → TestFlight 均不需要本地 Mac）：GitHub Actions 编译 → fastlane（`pilot` 上传，用 App Store Connect API Key 认证）→ TestFlight；上架审核走 App Store Connect 网页端。**fastlane 物料已就位**（`fastlane/Fastfile` + `Appfile`，`fastlane testflight_beta` 一条命令编译并上传；骨架占位，需 Apple 开发者账号的 API 密钥与签名配置后验证）。

## 打开方式

1. Xcode → Create New Project → iOS App；Interface=SwiftUI，Language=Swift，Storage=None；
2. 将 `ZYDiary/` 目录下源码拖入工程；把 `Resources/copy_templates.json` 加入 Target 的 Bundle Resources；
3. Info.plist 添加权限文案（PRD F0/F4）：相机 `NSCameraUsageDescription`、相册 `NSPhotoLibraryUsageDescription`、通知无需 Info 配置（运行时授权）；
4. LLM 网关配置：`UserDefaults` 写入 `llm.baseURL`（OpenAI 兼容端点）与 `llm.apiKey`、`llm.model`（供应商终审后填入，见主库待办）。

> 🔧 **推荐**：本目录已提供 XcodeGen 规格 `project.yml`——在任意环境（含 CI）执行 `xcodegen generate` 即可自动生成 `.xcodeproj`，免去上面第 1-3 步的手工配置。

## 文件 ↔ PRD 映射

| 文件 | 对应 |
|---|---|
| `App/ZYDiaryApp.swift` | 应用入口 + SwiftData 容器（PRD F5） |
| `App/RootTabView.swift` | 三 Tab 架构 + 中央 ＋（PRD §5.2） |
| `Models/Pet.swift` / `Models/Record.swift` | 数据模型（03 §3.2 结构化记录模型，逐字段对应） |
| `Views/CalendarView.swift` | F3 日历贴纸视图 + 空状态 |
| `Views/CareView.swift` | F4 照护四分区 + 快速录入 |
| `Views/MineView.swift` | F6 我的 + AI 开关（AppStorage） |
| `Views/SaveSheetView.swift` | F1/F2 保存页：贴纸模板 + AI 文案区（换一条≤3/自己写/不用文案） |
| `Services/LLMGateway.swift` | M2 文案网关：5s 超时 → 模板降级（兜底 F1），Prompt 同 03 §4.1 |
| `Services/CopyTemplates.swift` + `Resources/copy_templates.json` | K3 模板库（50 条，与主库同源） |
| `Services/RemindersService.swift` | M7 提醒排程：两段式本地通知（提前 3 天 + 当天），周期与 K1 同源 `[待复核]` |

## 工程约定

- 模块代号 `ZYDiary`（爪印日记拼音缩写），商店名仍为 `爪印日记 - 宠物照片日历 & 健康记录`；
- 所有 AI 产出展示必须带"AI 生成"标识（原则：合规 + 人确认）；
- 记录闭环（贴纸/备忘/提醒）不依赖任何网络能力——AI 故障时产品全功能可用（产品原则 §1.2-2）。

## 未完成（下阶段）

- 照片实拍/相册导入（当前保存页用占位 emoji）、贴纸渲染器（6 模板）、CloudKit 同步、埋点 SDK 接入、日记/共享/问答（V1.1/V1.2）。
