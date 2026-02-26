import Foundation
import SwiftUI

struct NetworkManager: NetworkManagerProtocol {
    private let service: APIService

    init(service: APIService) {
        self.service = service
    }

    func getBurgers(completion: @escaping ([FoodItem]) -> Void) {
        guard let request = Endpoint.getBurgers().request else {
            completion([])
            return
        }

        service.makeRequest(with: request, respModel: [FoodItem].self) { items, error in
            if let error {
                completion([])
                return
            }

            completion(items ?? [])
        }
    }
}
