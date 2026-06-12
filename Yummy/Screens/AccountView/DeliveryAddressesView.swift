import SwiftUI

/// Список сохранённых адресов доставки: выбор текущего, удаление и добавление
/// нового адреса через карту.
struct DeliveryAddressesView: View {

    @EnvironmentObject private var store: DeliveryAddressStore
    @Environment(\.dismiss) private var dismiss
    @State private var showingPicker = false

    var body: some View {
        NavigationStack {
            List {
                if store.addresses.isEmpty {
                    Text("No saved addresses yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.addresses, id: \.self) { address in
                        Button { store.select(address) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "location.fill").foregroundStyle(Color.pink)
                                Text(address).foregroundStyle(.primary)
                                Spacer()
                                if address == store.current {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.pink).fontWeight(.semibold)
                                }
                            }
                        }
                    }
                    .onDelete { store.remove(at: $0) }
                }
            }
            .navigationTitle("Delivery Addresses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { showingPicker = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingPicker) {
                LocationPickerView { _, address in store.addAndSelect(address) }
            }
        }
    }
}
