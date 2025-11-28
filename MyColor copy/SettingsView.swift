import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appData: AppData
    @State private var uiShareImage: UIImage? // UIKit用
    @State private var isShareSheetPresented = false
    
    var body: some View {
        NavigationStack {
            AppBackgroundView {
                List {
                    // MARK: - 見た目設定
                    Section("アプリの見た目") {
                        NavigationLink {
                            ThemeSettingsView()
                        } label: {
                            HStack {
                                Image(systemName: "paintbrush.fill").foregroundColor(.purple).frame(width: 30)
                                Text("テーマカラー・背景")
                            }
                        }
                        
                        NavigationLink {
                            LabelEditView()
                        } label: {
                            HStack {
                                Image(systemName: "tag.fill").foregroundColor(.blue).frame(width: 30)
                                Text("カテゴリラベル・収入カラー")
                            }
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))

                    // MARK: - 管理設定
                    Section("お金と予定") {
                        NavigationLink {
                            BudgetSettingsView()
                        } label: {
                            HStack {
                                Image(systemName: "yensign.circle.fill").foregroundColor(.orange).frame(width: 30)
                                Text("予算設定")
                            }
                        }
                        
                        NavigationLink {
                            OshiEventManagementView()
                        } label: {
                            HStack {
                                Image(systemName: "ticket.fill").foregroundColor(.pink).frame(width: 30)
                                Text("推し活イベント管理")
                            }
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))

                    // MARK: - その他
                    Section("その他") {
                        Button {
                            // 画像生成
                            if let img = ShareImageGenerator.generateUIImage(appData: appData) {
                                uiShareImage = img
                                isShareSheetPresented = true
                            }
                        } label: {
                            HStack {
                                Image(systemName: "square.and.arrow.up")
                                    .foregroundColor(.accentColor)
                                    .frame(width: 30)
                                Text("今月の推し活を共有")
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))
                }
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
            .navigationTitle("設定")
            // ✅ 修正: ActivityView (UIKit連携) を使用して共有シートを表示
            .sheet(isPresented: $isShareSheetPresented) {
                if let img = uiShareImage {
                    let text = "今月の推し活総額は ¥\(calculateMonthlyOshiTotal()) です！\n推しへの愛を可視化しました❤️ #MyColor #推し活家計簿\n\nアプリのダウンロードはこちら👇"
                    let url = URL(string: "https://apps.apple.com/jp/app/idXXXXXXXXXX")! // 本番URLに書き換えてください
                    
                    ActivityView(activityItems: [img, text, url])
                        .presentationDetents([.medium, .large])
                }
            }
        }
    }
    
    private func calculateMonthlyOshiTotal() -> Int {
        let calendar = Calendar.current
        let now = Date()
        guard let monthInterval = calendar.dateInterval(of: .month, for: now) else { return 0 }
        return appData.expenses
            .filter { monthInterval.contains($0.date) && $0.isOshi }
            .reduce(0) { $0 + $1.amount }
    }
}

// iOS標準の共有シート呼び出しラッパー
struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
