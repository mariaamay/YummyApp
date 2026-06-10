import Foundation

struct FoodItem: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let dsc: String
    let price: Double
    let img: String
    let rate: Int
    let country: String
    /// Категория, из которой пришло блюдо. В ответах API отсутствует —
    /// проставляется `NetworkManager` после загрузки и сохраняется в favorites/history.
    var category: MenuCategory?

    init(id: String, name: String, dsc: String, price: Double, img: String, rate: Int, country: String, category: MenuCategory? = nil) {
        self.id = id
        self.name = name
        self.dsc = dsc
        self.price = price
        self.img = img
        self.rate = rate
        self.country = country
        self.category = category
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // id может приходить как Int или String
        if let idInt = try? c.decode(Int.self, forKey: .id) {
            id = String(idInt)
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        name = try c.decode(String.self, forKey: .name)
        dsc = try c.decode(String.self, forKey: .dsc)
        // price может приходить как String или Double
        if let priceDouble = try? c.decode(Double.self, forKey: .price) {
            price = priceDouble
        } else if let priceStr = try? c.decode(String.self, forKey: .price), let v = Double(priceStr) {
            price = v
        } else {
            price = 0
        }
        img = try c.decode(String.self, forKey: .img)
        // rate может приходить как Int или Double
        if let rateInt = try? c.decode(Int.self, forKey: .rate) {
            rate = rateInt
        } else if let rateDouble = try? c.decode(Double.self, forKey: .rate) {
            rate = Int(rateDouble)
        } else {
            rate = 0
        }
        country = try c.decode(String.self, forKey: .country)
        // category в ответах API отсутствует; есть только в наших сохранённых данных.
        category = try? c.decode(MenuCategory.self, forKey: .category)
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, dsc, price, img, rate, country, category
    }
}

struct MockData {
    
    static let sampleFoodItem = FoodItem(
        id: "ribs-brisket-and-burnt-ends",
        name: "Joe's KC BBQ",
        dsc: "Joe's KC Ribs, Brisket & Burnt Ends",
        price: 110.99,
        img: "https://goldbelly.imgix.net/uploads/showcase_media_asset/image/79619/joes-kc-ribs-brisket-and-burnt-ends.6710e994980e485e6441b794717ad6fb.jpg?ixlib=react-9.0.2&auto=format&ar=1%3A1",
        rate: 4,
        country: "Kansas City, KS"
    )
}
