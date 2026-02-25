import SwiftUI
import PhotosUI

struct ThemeSettingsView: View {
    @EnvironmentObject private var appData: AppData
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    
    private let colorOptions: [String] = [
        "#FF3B30", "#FF2D55", "#E75480", "#FF69B4", "#FFB6C1",
        "#FF9500", "#FFCC00", "#FCE883",
        "#28CD41", "#7ED321", "#83D6DE",
        "#00C7BE", "#5AC8FA", "#007AFF", "#5856D6", "#004080",
        "#AF52DE", "#D8A7B1", "#8E44AD",
        "#A2845E", "#989898", "#333333", "#000000"
    ]

    var body: some View {
        AppBackgroundView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("テーマカラー（推し色）").font(.headline)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 12) {
                            ForEach(colorOptions, id: \.self) { hex in
                                let color = Color(hex: hex) ?? .accentColor
                                let isSelected = appData.theme.primaryColorHex.uppercased() == hex.uppercased()
                                Button {
                                    withAnimation {
                                        appData.theme.primaryColorHex = hex
                                        appData.theme.backgroundStyle = .themeColor
                                        appData.save()
                                    }
                                    HapticManager.shared.selection()
                                } label: {
                                    Circle().fill(color).frame(width: 44, height: 44)
                                        .overlay(Circle().stroke(Color.white, lineWidth: isSelected ? 3 : 0))
                                        .shadow(color: color.opacity(0.5), radius: isSelected ? 5 : 0)
                                        .scaleEffect(isSelected ? 1.1 : 1.0)
                                }
                            }
                        }
                    }
                    .padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("背景設定").font(.headline)
                        
                        Toggle(isOn: Binding(
                            get: { appData.theme.backgroundStyle == .themeColor },
                            set: { isOn in withAnimation { appData.theme.backgroundStyle = isOn ? .themeColor : .systemBackground; appData.save() } }
                        )) {
                            HStack { Image(systemName: "paintpalette.fill").foregroundColor(.purple); Text("推し色グラデーション背景") }
                        }
                        
                        Divider()
                        
                        PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                            HStack {
                                Image(systemName: "photo").foregroundColor(.blue); Text("推しの写真を背景にする"); Spacer()
                                if appData.theme.backgroundStyle == .image { Image(systemName: "checkmark.circle.fill").foregroundColor(.green) }
                            }.foregroundColor(.primary)
                        }
                        .onChange(of: selectedPhotoItem) { _, newItem in
                            Task {
                                if let data = try? await newItem?.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                                    await MainActor.run { appData.saveBackgroundImage(image) }
                                }
                            }
                        }
                        
                        if appData.theme.backgroundStyle == .image {
                            Button("写真を削除して色に戻す") { withAnimation { appData.removeBackgroundImage() } }.font(.caption).foregroundColor(.red)
                        }
                    }
                    .padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                }.padding()
            }.scrollContentBackground(.hidden).background(Color.clear)
        }.navigationTitle("テーマ設定")
    }
    private func isLightColor(_ color: Color) -> Bool { return false } // 簡略化
}
