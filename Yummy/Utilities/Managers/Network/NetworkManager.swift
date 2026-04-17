import Foundation
import SwiftUI

struct NetworkManager: NetworkManagerProtocol {
    private let service: APIService

    init(service: APIService) {
        self.service = service
    }

    func fetchItems(for category: MenuCategory) async throws -> [FoodItem] {
        guard let request = Endpoint.getCategory(category).request else {
            throw APIError.invalidResponse("Invalid request for \(category.rawValue.capitalized).")
        }

        let items: [FoodItem] = try await service.makeRequest(with: request, respModel: [FoodItem].self)
        return items
    }
}
