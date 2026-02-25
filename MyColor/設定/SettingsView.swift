import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appData: AppData
    @State private var shareImage: Image?
    
    var body: some View {
        NavigationStack {
            AppBackgroundView {
                List {
                    Section("アプリの見た目") {
                        NavigationLink {
                            ThemeSettingsView()
                        } label: {
                            HStack {
                                Image(systemName: "paintbrush.fill")
                                    .foregroundColor(.purple)
                                    .frame(width: 30)
                                Text("テーマカラー・背景")
                            }
                        }
                        
                        NavigationLink {
                            LabelEditView()
                        } label: {
                            HStack {
                                Image(systemName: "tag.fill")
                                    .foregroundColor(.blue)
                                    .frame(width: 30)
                                Text("カテゴリラベル・収入カラー")
                            }
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))

                    Section("お金と予定") {
                        NavigationLink {
                            BudgetSettingsView()
                        } label: {
                            HStack {
                                Image(systemName: "yensign.circle.fill")
                                    .foregroundColor(.orange)
                                    .frame(width: 30)
                                Text("予算設定")
                            }
                        }
                        
                        NavigationLink {
                            OshiEventManagementView()
                        } label: {
                            HStack {
                                Image(systemName: "ticket.fill")
                                    .foregroundColor(.pink)
                                    .frame(width: 30)
                                Text("推し活イベント管理")
                            }
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))

                    Section("その他") {
                        if let image = shareImage {
                            let shareText = "今月の推し活総額は ¥\(calculateMonthlyOshiTotal()) です！ #MyColor #推し活家計簿"
                            
                            ShareLink(
                                item: image,
                                message: Text(shareText),
                                preview: SharePreview("今月の推し活", image: image)
                            ) {
                                HStack {
                                    Image(systemName: "square.and.arrow.up")
                                        .foregroundColor(.accentColor)
                                        .frame(width: 30)
                                    Text("今月の推し活を共有")
                                        .foregroundColor(.primary)
                                }
                            }
                        } else {
                            Text("読み込み中...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))
                }
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
            .navigationTitle("設定")
            .onAppear {
                if shareImage == nil {
                    shareImage = ShareImageGenerator.generate(appData: appData)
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
