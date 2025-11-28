import SwiftUI

struct OshiEventEditView: View {
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) var dismiss
    
    let editingEvent: OshiEvent?
    
    @State private var title: String; @State private var date: Date; @State private var icon: String; @State private var budgetString: String; @State private var memo: String
    
    private let availableIcons = [
        "ticket.fill", "mic.fill", "gift.fill", "heart.fill", "star.fill",
        "crown.fill", "music.note", "guitars.fill", "headphones", "camera.fill",
        "video.fill", "film.fill", "airplane", "tram.fill", "car.fill",
        "map.fill", "flag.fill", "tag.fill", "bookmark.fill", "calendar",
        "person.2.fill", "figure.dance", "sparkles", "moon.stars.fill", "sun.max.fill"
    ]
    
    init(event: OshiEvent? = nil, initialDate: Date? = nil) {
        self.editingEvent = event
        _title = State(initialValue: event?.title ?? "")
        _date = State(initialValue: event?.date ?? initialDate ?? Date())
        _icon = State(initialValue: event?.icon ?? "ticket.fill")
        _budgetString = State(initialValue: event?.budget.map(String.init) ?? "")
        _memo = State(initialValue: event?.memo ?? "")
    }
    
    var body: some View {
        NavigationStack {
            AppBackgroundView {
                ScrollView {
                    VStack(spacing: 24) {
                        
                        // MARK: - 入力フォーム
                        VStack(spacing: 20) {
                            // タイトル
                            VStack(alignment: .leading, spacing: 8) {
                                Text("イベント名").font(.headline)
                                TextField("例: 全国ツアー 東京公演", text: $title).padding().background(Color(uiColor: .secondarySystemGroupedBackground).opacity(0.5)).cornerRadius(12)
                            }
                            
                            // 開催日
                            DatePicker("開催日", selection: $date, displayedComponents: .date)
                                .padding().background(Color(uiColor: .secondarySystemGroupedBackground).opacity(0.5)).cornerRadius(12)
                            
                            // 予算
                            VStack(alignment: .leading, spacing: 8) {
                                Text("目標予算 (任意)").font(.headline)
                                TextField("例: 50000", text: $budgetString).keyboardType(.numberPad).padding().background(Color(uiColor: .secondarySystemGroupedBackground).opacity(0.5)).cornerRadius(12)
                            }
                            
                            // アイコン選択
                            VStack(alignment: .leading, spacing: 12) {
                                Text("アイコン").font(.headline)
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 12) {
                                    ForEach(availableIcons, id: \.self) { iconName in
                                        Image(systemName: iconName)
                                            .font(.title2).frame(width: 44, height: 44)
                                            .background(icon == iconName ? appData.theme.primaryColor : Color(uiColor: .secondarySystemGroupedBackground).opacity(0.5))
                                            .foregroundColor(icon == iconName ? .white : .primary).clipShape(Circle())
                                            .onTapGesture { icon = iconName; HapticManager.shared.selection() }
                                    }
                                }.padding().background(Color(uiColor: .secondarySystemGroupedBackground).opacity(0.5)).cornerRadius(12)
                            }
                            
                            // メモ
                            VStack(alignment: .leading, spacing: 8) {
                                Text("メモ (任意)").font(.headline)
                                TextField("詳細や意気込みなど", text: $memo, axis: .vertical).lineLimit(3...5).padding().background(Color(uiColor: .secondarySystemGroupedBackground).opacity(0.5)).cornerRadius(12)
                            }
                        }.padding().background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                        
                        // 削除ボタン (編集時のみ)
                        if editingEvent != nil {
                            Button(role: .destructive) { if let event = editingEvent { appData.deleteEvent(event); HapticManager.shared.medium(); dismiss() } } label: { Text("このイベントを削除").foregroundColor(.red) }
                        }
                        
                        // 保存ボタン
                        Button { save() } label: {
                            Text("保存").font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding()
                                .background(title.isEmpty ? Color.gray : appData.theme.primaryColor).cornerRadius(16)
                        }.disabled(title.isEmpty)
                    }.padding()
                }
            }
            .navigationTitle(editingEvent == nil ? "イベント作成" : "イベント編集").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完了") { UIApplication.shared.endEditing() } }
            }
        }
    }
    
    private func save() {
        let newBudget = Int(budgetString.filter { $0.isNumber })
        
        if var event = editingEvent {
            event.title = title; event.date = date; event.icon = icon; event.budget = newBudget; event.memo = memo
            appData.addOrUpdateEvent(event)
        } else {
            let newEvent = OshiEvent(title: title, date: date, icon: icon, budget: newBudget, memo: memo)
            appData.addOrUpdateEvent(newEvent)
        }
        HapticManager.shared.success(); dismiss()
    }
}
