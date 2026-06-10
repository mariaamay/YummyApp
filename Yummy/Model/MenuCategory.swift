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
        case .bbqs: return "BBQs"
        case .bestFoods: return "Best foods"
        case .breads: return "Breads"
        case .burgers: return "Burgers"
        case .chocolates: return "Chocolates"
        case .desserts: return "Desserts"
        case .drinks: return "Drinks"
        case .friedChicken: return "Fried chicken"
        case .iceCream: return "Ice cream"
        case .pizzas: return "Pizzas"
        case .porks: return "Porks"
        case .sandwiches: return "Sandwiches"
        case .sausages: return "Sausages"
        case .steaks: return "Steaks"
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
