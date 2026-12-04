import Foundation

/// K3 本地文案模板库加载与抽取（与主库 `knowledge/local_copy_templates.json` 同源，作为 Bundle 资源）
final class CopyTemplates {
    static let shared = CopyTemplates()
    private struct Scene: Decodable { let key: String; let templates: [String] }
    private struct Doc: Decodable { let scenes: [Scene] }
    private(set) var scenes: [Scene] = []

    private init() {
        if let url = Bundle.main.url(forResource: "copy_templates", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let doc = try? JSONDecoder().decode(Doc.self, from: data) {
            scenes = doc.scenes
        }
    }

    /// 随机场景随机模板，替换 {pet_name}；库缺失时返回通用兜底
    func random(petName: String) -> String {
        guard let scene = scenes.randomElement(), let t = scene.templates.randomElement() else {
            return "今天也是被\(petName)治愈的一天"
        }
        return t.replacingOccurrences(of: "{pet_name}", with: petName)
    }
}
