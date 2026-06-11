import Foundation

enum MenuCategory: String, CaseIterable, Identifiable, Hashable, Codable {
    case bbqs
    case bestFoods = "Best Foods"
    case breads
    case burgers
    case chocolates
    case desserts
    case drinks
    case friedChicken = "Fried Chicken"
    case iceCream = "Ice Cream"
    case pizzas
    case porks
    case sandwiches
    case sausages
    case steaks

    var id: String { rawValue }

    /// Короткое имя для UI (чипы, заголовки).
    var title: String {
        switch self {
        case .bbqs: return String(localized: "BBQs")
        case .bestFoods: return String(localized: "Best foods")
        case .breads: return String(localized: "Breads")
        case .burgers: return String(localized: "Burgers")
        case .chocolates: return String(localized: "Chocolates")
        case .desserts: return String(localized: "Desserts")
        case .drinks: return String(localized: "Drinks")
        case .friedChicken: return String(localized: "Fried chicken")
        case .iceCream: return String(localized: "Ice cream")
        case .pizzas: return String(localized: "Pizzas")
        case .porks: return String(localized: "Porks")
        case .sandwiches: return String(localized: "Sandwiches")
        case .sausages: return String(localized: "Sausages")
        case .steaks: return String(localized: "Steaks")
        }
    }

    var path: String {
        switch self {
            case .bbqs: return Constants.bbqsPath
            case .bestFoods: return Constants.bestFoodsPath
            case .breads: return Constants.breadsPath
            case .burgers: return Constants.burgersPath
            case .chocolates: return Constants.chocolatesPath
            case .desserts: return Constants.dessertsPath
            case .drinks: return Constants.drinksPath
            case .friedChicken: return Constants.friedChickenPath
            case .iceCream: return Constants.iceCreamPath
            case .pizzas: return Constants.pizzasPath
            case .porks: return Constants.porksPath
            case .sandwiches: return Constants.sandwichesPath
            case .sausages: return Constants.sausagesPath
            case .steaks: return Constants.steaksPath
        }
    }
}
