import SwiftUI
import PhotosUI

struct ThemeSettingsView: View {
    @EnvironmentObject private var appData: AppData
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    
    var body: some View {
        AppBackgroundView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .center, spacing: 20) {
                        HStack { Text("テーマカラー（推し色）").font(.headline); Spacer() }
                        Circle().fill(appData.theme.primaryColor).frame(width: 60, height: 60).shadow(color: appData.theme.primaryColor.opacity(0.5), radius: 10)
                        
                        // PreciseColorPicker は後続のファイルで定義されます
                        Color.clear.frame(height: 340) // Placeholder
                    }
                    .padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 16) {
                        Text("背景スタイル").font(.headline)
                        Picker("スタイル", selection: Binding(get: { appData.theme.backgroundStyle == .image ? .themeColor : appData.theme.backgroundStyle }, set: { newStyle in withAnimation { appData.theme.backgroundStyle = newStyle; appData.save() } })) {
                            Text("グラデーション").tag(BackgroundStyle.themeColor); Text("単色").tag(BackgroundStyle.solidColor); Text("シンプル").tag(BackgroundStyle.systemBackground)
                        }.pickerStyle(.segmented)
                        Divider()
                        HStack {
                            Image(systemName: "photo").foregroundColor(.blue); Text("推しの写真を背景にする"); Spacer()
                            if appData.theme.backgroundStyle == .image { Image(systemName: "checkmark.circle.fill").foregroundColor(.green) }
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) { Text(appData.theme.backgroundStyle == .image ? "変更" : "選択").font(.subheadline).padding(.horizontal, 12).padding(.vertical, 6).background(Color.secondary.opacity(0.1)).cornerRadius(8) }
                        }
                        .onChange(of: selectedPhotoItem) { _, newItem in Task { if let d = try? await newItem?.loadTransferable(type: Data.self), let i = UIImage(data: d) { await MainActor.run { appData.saveBackgroundImage(image) } } } }
                        if appData.theme.backgroundStyle == .image { Button("写真を削除して色に戻す") { withAnimation { appData.removeBackgroundImage() } }.font(.caption).foregroundColor(.red) }
                    }.padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                }.padding()
            }.scrollContentBackground(.hidden).background(Color.clear)
        }.navigationTitle("テーマ設定")
    }
}
