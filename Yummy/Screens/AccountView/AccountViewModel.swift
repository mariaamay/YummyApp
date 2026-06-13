import SwiftUI

@MainActor
final class AccountViewModel: ObservableObject {
    @AppStorage("user") private var userData: Data?
    @Published var user = User()
    @Published var alertItem: AlertItem?

    // MARK: - Display

    /// Имя для приветствия — дефолт «Foodie», если профиль пустой.
    var firstName: String {
        user.firstName.isEmpty ? String(localized: "Foodie") : user.firstName
    }

    /// «Имя Ф.» — фамилия сокращается до инициала.
    var displayName: String {
        user.lastName.isEmpty ? firstName : "\(firstName) \(user.lastName.prefix(1))."
    }
    
    var isValidForm: Bool {
        guard !user.firstName.isEmpty && !user.lastName.isEmpty && !user.email.isEmpty else {
            alertItem = AlertContext.invalidForm
            return false
        }

        guard user.email.isValidEmail else {
            alertItem = AlertContext.invalidEmail
            return false
        }
        return true
    }

    // MARK: - Persistence

    func saveChanges() {
        guard isValidForm else { return }
        
        do {
            let data = try JSONEncoder().encode(user)
            userData = data
            alertItem = AlertContext.userSaveSuccess
        } catch {
            alertItem = AlertContext.invalidUserData
        }
    }
        
    func retrieveUser() {
        guard let userData else { return }
        do {
            user = try JSONDecoder().decode(User.self, from: userData)
        } catch {
            alertItem = AlertContext.invalidUserData
        }
    }
}
