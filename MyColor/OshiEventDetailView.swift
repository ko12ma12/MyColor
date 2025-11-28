import SwiftUI

struct OshiEventDetailView: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss

    let oshiEvent: OshiEvent
    @State private var selectedImageItem: ImageSheetItem? = nil

    private var eventExpenses: [Expense] {
        appData.expenses.filter { $0.eventID == oshiEvent.id }.sorted(using: KeyPathComparator(\.date))
    }
    private var photoExpenses: [Expense] { eventExpenses.filter { $0.imageFileName != nil } }

    var body: some View {
        AppBackgroundView {
            ScrollView {
                VStack(spacing: 24) {
                    summaryCard.background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                    
                    if !photoExpenses.isEmpty {
                        albumSection.background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    
                    timelineSection.background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding()
            }
            .scrollContentBackground(.hidden).background(Color.clear)
        }
        .navigationTitle(oshiEvent.title)
        .sheet(item: $selectedImageItem) { item in
            ImageViewer(fileName: item.fileName).environmentObject(appData)
        }
    }

    private var summaryCard: some View {
        let total = eventExpenses.reduce(0) { $0 + $1.amount }
        return VStack(alignment: .leading, spacing: 16) {
            HStack { Text("イベント情報").font(.headline); Spacer(); Text(dateString(oshiEvent.date)).font(.caption).foregroundColor(.secondary) }
            VStack {
                Text("このイベントに使った金額").font(.caption).foregroundColor(.secondary)
                Text("¥\(total)").font(.system(size: 42, weight: .bold, design: .rounded)).foregroundColor(.pink)
            }.frame(maxWidth: .infinity).padding(.vertical)
        }.padding()
    }

    private var albumSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Image(systemName: "photo.on.rectangle.angled").foregroundColor(.purple); Text("思い出アルバム").font(.headline) }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(photoExpenses) { expense in
                        if let f = expense.imageFileName, let img = appData.loadExpenseImage(fileName: f) {
                            Button {
                                selectedImageItem = ImageSheetItem(id: f)
                                HapticManager.shared.selection()
                            } label: {
                                VStack(alignment: .leading, spacing: 0) {
                                    Image(uiImage: img).resizable().scaledToFill()
                                        .frame(width: 160, height: 160).clipped()
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(dateString(expense.date)).font(.caption2).foregroundColor(.secondary)
                                        Text(expense.title).font(.subheadline.bold()).lineLimit(1).foregroundColor(.primary)
                                        Text("¥\(expense.amount)").font(.caption.bold()).foregroundColor(.primary)
                                        if !expense.memo.isEmpty {
                                            Text(expense.memo).font(.caption2).foregroundColor(.secondary).lineLimit(2)
                                        }
                                    }
                                    .padding(10)
                                    .frame(width: 160, alignment: .leading)
                                    .background(Color.black.opacity(0.05))
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
        }.padding()
    }
    
    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("支出履歴").font(.headline)
            if eventExpenses.isEmpty { Text("なし").font(.caption).foregroundColor(.secondary) }
            else {
                ForEach(eventExpenses) { e in
                    HStack {
                        Text(dateString(e.date)).font(.caption).foregroundColor(.secondary)
                        Text(e.title).font(.subheadline)
                        Spacer()
                        Text("¥\(e.amount)").font(.headline)
                    }.padding(.vertical, 4)
                    Divider()
                }
            }
        }.padding()
    }
    
    private func dateString(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "M/d(E)"; return f.string(from: d) }
}

struct ImageSheetItem: Identifiable {
    let id: String
    var fileName: String { id }
}

struct ImageViewer: View {
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) var dismiss
    let fileName: String

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if let image = appData.loadExpenseImage(fileName: fileName) {
                Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Text("画像の読み込みに失敗しました").foregroundColor(.white)
            }
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill").font(.title).foregroundColor(.white.opacity(0.8)).padding()
            }
        }
    }
}
