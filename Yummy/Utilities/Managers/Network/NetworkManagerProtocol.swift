protocol NetworkManagerProtocol {

    func getBurgers(completion: @escaping ([FoodItem]) -> Void)
}
