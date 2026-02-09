import SwiftUI
import PhotosUI
import UIKit
import ImageIO

struct ProfileSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.displayScale) private var displayScale

    @AppStorage("profileName") private var profileName: String = "Вадим"
    @AppStorage("dailyGoal") private var dailyGoal: Int = 3
    @AppStorage("profileAvatar") private var profileAvatar: String = "person.fill"
    @AppStorage("profileAvatarColor") private var profileAvatarColor: String = "accent"
    @AppStorage("profileAvatarImage") private var profileAvatarImage: Data?

    @State private var selectedPhoto: PhotosPickerItem?
    @State private var pendingImage: UIImage?
    @State private var showCropper: Bool = false
    @State private var isLoadingPhoto: Bool = false

    private let avatars: [String] = [
        "person.fill",
        "graduationcap.fill",
        "book.fill",
        "sparkles",
        "bolt.fill",
        "flame.fill",
        "star.fill",
        "leaf.fill"
    ]

    private let colors: [(label: String, value: String, color: Color)] = [
        ("Синий", "accent", AppTheme.accent),
        ("Тёплый", "warm", AppTheme.accentWarm),
        ("Свежий", "fresh", AppTheme.accentFresh),
        ("Тёмный", "ink", AppTheme.ink)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                DiaryBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        DiaryFormSection(title: "Имя") {
                            TextField("Ваше имя", text: $profileName)
                                .font(AppTheme.title(18))
                                .foregroundStyle(AppTheme.ink)
                        }

                        DiaryFormSection(title: "Аватар") {
                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                HStack(spacing: 12) {
                                    avatarPreview
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Выбрать фото из галереи")
                                            .font(AppTheme.title(16))
                                            .foregroundStyle(AppTheme.ink)
                                        Text("Или используйте иконку ниже")
                                            .font(AppTheme.body(12))
                                            .foregroundStyle(AppTheme.ink.opacity(0.6))
                                    }
                                    Spacer()
                                    if isLoadingPhoto {
                                        ProgressView()
                                            .progressViewStyle(.circular)
                                    }
                                }
                                .padding(.vertical, 4)
                            }

                            LazyVGrid(columns: Array(repeating: .init(.flexible(), spacing: 8), count: 4), spacing: 8) {
                                ForEach(avatars, id: \.self) { icon in
                                    Button {
                                        profileAvatar = icon
                                        profileAvatarImage = nil
                                    } label: {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(AppTheme.cardTop)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .stroke(profileAvatar == icon ? AppTheme.accent : AppTheme.cardStroke, lineWidth: 1.5)
                                                )
                                            Image(systemName: icon)
                                                .font(.system(size: 20, weight: .bold))
                                                .foregroundStyle(avatarColor)
                                        }
                                        .frame(height: 48)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        DiaryFormSection(title: "Цвет") {
                            HStack(spacing: 8) {
                                ForEach(colors, id: \.value) { item in
                                    Button {
                                        profileAvatarColor = item.value
                                    } label: {
                                        HStack(spacing: 6) {
                                            Circle()
                                                .fill(item.color)
                                                .frame(width: 12, height: 12)
                                            Text(item.label)
                                                .font(AppTheme.body(12))
                                        }
                                        .padding(.vertical, 6)
                                        .padding(.horizontal, 10)
                                        .background(
                                            Capsule()
                                                .fill(profileAvatarColor == item.value ? item.color.opacity(0.2) : AppTheme.cardTop)
                                        )
                                        .overlay(
                                            Capsule()
                                                .stroke(profileAvatarColor == item.value ? item.color : AppTheme.cardStroke, lineWidth: 1)
                                        )
                                        .foregroundStyle(profileAvatarColor == item.value ? item.color : AppTheme.ink.opacity(0.7))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        DiaryFormSection(title: "Цель") {
                            Stepper("Задач в день: \(dailyGoal)", value: $dailyGoal, in: 1...12)
                                .font(AppTheme.body(13))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Профиль")
            .navigationBarTitleDisplayMode(.inline)
            .tint(AppTheme.accent)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .onChange(of: selectedPhoto) { _, newItem in
            guard let newItem else { return }
            isLoadingPhoto = true
            Task {
                guard let data = try? await newItem.loadTransferable(type: Data.self) else {
                    isLoadingPhoto = false
                    return
                }
                let targetSize = CGSize(width: 3000, height: 3000)
                let image = downsampleImage(data: data, to: targetSize, scale: displayScale)
                pendingImage = image
                showCropper = image != nil
                isLoadingPhoto = false
            }
        }
        .fullScreenCover(isPresented: $showCropper) {
            if let image = pendingImage {
                AvatarCropperView(image: image) {
                    showCropper = false
                    pendingImage = nil
                } onSave: { cropped in
                    profileAvatarImage = cropped.jpegData(compressionQuality: 0.9)
                    showCropper = false
                    pendingImage = nil
                }
            }
        }
    }

    private var avatarColor: Color {
        switch profileAvatarColor {
        case "warm": return AppTheme.accentWarm
        case "fresh": return AppTheme.accentFresh
        case "ink": return AppTheme.ink
        default: return AppTheme.accent
        }
    }

    private var avatarPreview: some View {
        Group {
            if let data = profileAvatarImage, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.accent.opacity(0.3), AppTheme.accentWarm.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: profileAvatar)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(avatarColor)
                }
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(Circle())
        .overlay(Circle().stroke(AppTheme.cardStroke, lineWidth: 1))
    }

    private func downsampleImage(data: Data, to size: CGSize, scale: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceShouldCache: false
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, options as CFDictionary) else { return nil }
        let maxPixelSize = max(size.width, size.height) * scale
        let downsampleOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, downsampleOptions as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

#Preview {
    ProfileSettingsView()
}
