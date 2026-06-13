import SwiftUI
import PhotosUI

struct MemberCardView: View {
    let displayName: String
    let level: LoyaltyLevel
    let points: Int
    let pointsToNext: Int
    let progress: Double
    let orders: Int
    let favorites: Int
    let coupons: Int
    let spent: Double
    
    @AppStorage("profilePhoto") private var photoData: Data?
    @State private var photoItem: PhotosPickerItem?
    
    var body: some View {
        VStack(spacing: 18) {
            HStack(alignment: .top, spacing: 16) {
                ZStack(alignment: .bottomTrailing) {
                    avatar
                    // Карандаш = выбрать фото профиля через PhotosPicker.
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Image(systemName: "pencil")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.primary)
                            .padding(6)
                            .background(Circle().fill(Color(.systemBackground)))
                            .overlay(Circle().stroke(Color(.systemGray5)))
                    }
                    .onChange(of: photoItem) { _, newItem in
                        Task {
                            if let data = try? await newItem?.loadTransferable(type: Data.self) {
                                photoData = data
                            }
                        }
                    }
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(displayName)
                            .font(.title2.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        memberBadge
                    }
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill").foregroundStyle(.yellow)
                        Text("\(points)").font(.headline)
                        Text("points").foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    progressRow
                }
                Spacer(minLength: 0)
            }
            
            Divider()
            statsRow
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.pink.opacity(0.16), Color.pink.opacity(0.04)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

extension MemberCardView {
    @ViewBuilder
    private var avatar: some View {
        if let photoData, let uiImage = UIImage(data: photoData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 76, height: 76)
                .clipShape(Circle())
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 76, height: 76)
                .foregroundStyle(Color.pink)
        }
    }

    private var memberBadge: some View {
        HStack(spacing: 4) {
            Text("👑")
            Text(String(localized: "\(level.title) Member"))
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(Color(red: 0.72, green: 0.52, blue: 0.12))
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Capsule().fill(Color.yellow.opacity(0.25)))
    }

    private var progressRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemGray5)).frame(height: 6)
                    Capsule().fill(Color.pink)
                        .frame(width: max(6, geo.size.width * progress), height: 6)
                }
            }
            .frame(height: 6)
            HStack {
                Spacer()
                Text(String(localized: "\(pointsToNext) pts to Platinum"))
                    .font(.caption).foregroundStyle(.secondary)
                Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            stat(icon: "bag", value: "\(orders)", title: String(localized: "Orders"))
            divider
            stat(icon: "heart", value: "\(favorites)", title: String(localized: "Favorites"))
            divider
            stat(icon: "ticket", value: "\(coupons)", title: String(localized: "Coupons"))
            divider
            stat(icon: "dollarsign.circle", value: String(format: "$%.0f", spent), title: String(localized: "Spent"))
        }
    }

    private var divider: some View {
        Rectangle().fill(Color(.systemGray5)).frame(width: 1, height: 40)
    }

    private func stat(icon: String, value: String, title: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon).font(.title3).foregroundStyle(.primary)
            Text(value).font(.headline).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

