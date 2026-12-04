import Foundation
import SwiftData

@Model
final class Pet {
    var name: String
    var species: String        // "cat" | "dog"
    var breed: String?
    var birthday: Date?
    @Attribute(.externalStorage) var avatarData: Data?
    var createdAt: Date

    init(name: String, species: String, breed: String? = nil, birthday: Date? = nil) {
        self.name = name
        self.species = species
        self.breed = breed
        self.birthday = birthday
        self.createdAt = Date()
    }
}
