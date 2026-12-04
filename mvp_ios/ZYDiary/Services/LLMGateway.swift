import Foundation

/// M2 文案网关（03 §4.1）：OpenAI 兼容 /chat/completions，超时 5s，失败静默降级到 K3 模板库（兜底 F1）。
/// 配置：UserDefaults `llm.baseURL` / `llm.apiKey` / `llm.model`（供应商终审后填入）。
final class LLMGateway {
    static let shared = LLMGateway()

    struct CopyResult: Codable { let copy: String; let tags: [String]? }
    enum Outcome { case success(CopyResult, ai: Bool); case fallback(String) }

    private var baseURL: String { UserDefaults.standard.string(forKey: "llm.baseURL") ?? "" }
    private var apiKey: String { UserDefaults.standard.string(forKey: "llm.apiKey") ?? "" }
    private var model: String { UserDefaults.standard.string(forKey: "llm.model") ?? "" }

    /// Prompt 与约束同 03 §4.1：严格 JSON、≤30 字、禁医疗词、可换一条（上限由调用方控制 ≤3）
    func generateCopy(petName: String, petType: String, scene: String) async -> Outcome {
        guard !baseURL.isEmpty, !apiKey.isEmpty else { return .fallback(CopyTemplates.shared.random(petName: petName)) }
        let system = #"你是宠物日记App的文案助手。输出严格JSON：{"copy":"≤30字可爱文案","tags":["标签"]}。禁止医疗词汇与病情描述，禁止编造具体事件。"#
        let user: [String: Any] = ["pet_name": petName, "pet_type": petType, "scene": scene]
        guard let payload = try? JSONSerialization.data(withJSONObject: ["user": user], options: []) ,
              let userJSON = String(data: payload, encoding: .utf8) else {
            return .fallback(CopyTemplates.shared.random(petName: petName))
        }
        let body: [String: Any] = [
            "model": model, "temperature": 0.3,
            "messages": [["role": "system", "content": system], ["role": "user", "content": userJSON]]
        ]
        var req = URLRequest(url: URL(string: baseURL + "/chat/completions")!)
        req.timeoutInterval = 5                       // 兜底 F1 阈值
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer " + apiKey, forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
            let result = try JSONDecoder().decode(CopyResult.self, from: Data(chat.choices[0].message.content.utf8))
            guard result.copy.count <= 30, !result.copy.isEmpty else { throw GatewayError.invalid }
            return .success(result, ai: true)
        } catch {
            return .fallback(CopyTemplates.shared.random(petName: petName))   // 静默降级，界面无差异
        }
    }

    struct ChatResponse: Codable {
        struct Choice: Codable { struct Msg: Codable { let content: String }; let message: Msg }
        let choices: [Choice]
    }
    enum GatewayError: Error { case invalid }
}
