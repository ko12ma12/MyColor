import SwiftUI
import PhotosUI

struct EditExpenseView: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    let originalExpense: Expense
    
    @State private var title: String
    @State private var amountText: String
    @State private var date: Date
    @State private var selectedLabelID: UUID?
    @State private var memo: String
    @State private var selectedEventID: UUID?
    @State private var isOshi: Bool
    
    // 写真用
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedImage: UIImage? = nil
    @State private var isImageDeleted: Bool = false
    
    @State private var showCategorySheet = false
    @FocusState private var focusedField: Field?
    private enum Field { case title, amount, memo }
    
    init(expense: Expense) {
        originalExpense = expense
        _title           = State(initialValue: expense.title)
        _amountText      = State(initialValue: String(expense.amount))
        _date            = State(initialValue: expense.date)
        _selectedLabelID = State(initialValue: expense.labelTagID)
        _memo            = State(initialValue: expense.memo)
        _selectedEventID = State(initialValue: expense.eventID)
        _isOshi          = State(initialValue: expense.isOshi)
    }
    
    var body: some View {
        NavigationStack {
            // ★ テーマ設定（写真 / 色）対応の背景
            AppBackgroundView {
                ScrollView {
                    VStack(spacing: 20) {
                        
                        // MARK: - 推し活・通常 切り替え
                        HStack(spacing: 12) {
                            Button { withAnimation { isOshi = false } } label: {
                                VStack {
                                    Image(systemName: "cart.fill")
                                    Text("通常支出").font(.caption.bold())
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    isOshi ? Color.white.opacity(0.25) : Color.white.opacity(0.8)
                                )
                                .foregroundColor(isOshi ? .secondary : .accentColor)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(isOshi ? Color.clear : Color.accentColor, lineWidth: 2)
                                )
                            }
                            
                            Button { withAnimation { isOshi = true } } label: {
                                VStack {
                                    Image(systemName: "sparkles")
                                    Text("推し活").font(.caption.bold())
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(
                                    isOshi ? Color.pink.opacity(0.2) : Color.white.opacity(0.25)
                                )
                                .foregroundColor(isOshi ? .pink : .secondary)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(isOshi ? Color.pink : Color.clear, lineWidth: 2)
                                )
                            }
                        }
                        .padding(.horizontal)
                        
                        // MARK: - 金額・タイトル
                        VStack(spacing: 0) {
                            HStack {
                                Text("¥")
                                    .font(.title2)
                                    .foregroundColor(.secondary)
                                
                                TextField("0", text: $amountText)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 44, weight: .bold, design: .rounded))
                                    .foregroundColor(isOshi ? .pink : appData.theme.primaryColor)
                                    .focused($focusedField, equals: .amount)
                            }
                            .padding()
                            
                            Divider().padding(.leading)
                            
                            TextField("タイトル", text: $title)
                                .font(.body)
                                .padding()
                                .focused($focusedField, equals: .title)
                                .submitLabel(.done)
                                .foregroundColor(appData.theme.textColor)
                        }
                        // ★ 背景写真が透けて見えるカード
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        // MARK: - 詳細設定
                        VStack(spacing: 0) {
                            Button { showCategorySheet = true } label: {
                                HStack {
                                    Text("カテゴリ")
                                        .foregroundColor(appData.theme.textColor)
                                    Spacer()
                                    Text(
                                        selectedLabelID == nil
                                        ? "未選択"
                                        : appData.labels.first(where: { $0.id == selectedLabelID })?.name ?? ""
                                    )
                                    .foregroundColor(.secondary)
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                            }
                            
                            Divider().padding(.leading)
                            
                            DatePicker("日付", selection: $date, displayedComponents: .date)
                                .padding()
                                .environment(\.locale, Locale(identifier: "ja_JP"))
                                .colorScheme(.light)
                            
                            if isOshi {
                                Divider().padding(.leading)
                                HStack {
                                    Text("イベント")
                                        .foregroundColor(appData.theme.textColor)
                                    Spacer()
                                    Picker("", selection: $selectedEventID) {
                                        Text("なし").tag(UUID?.none)
                                        ForEach(appData.events) { e in
                                            Text(e.title).tag(Optional(e.id))
                                        }
                                    }
                                    .tint(.secondary)
                                }
                                .padding()
                            }
                            
                            Divider().padding(.leading)
                            
                            // 写真選択
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                HStack {
                                    Text("写真")
                                        .foregroundColor(appData.theme.textColor)
                                    Spacer()
                                    if let image = selectedImage {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 40, height: 40)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                                            )
                                    } else if !isImageDeleted && originalExpense.imageFileName != nil {
                                        Image(systemName: "photo")
                                            .foregroundColor(.secondary)
                                    } else {
                                        Image(systemName: "camera")
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding()
                            }
                            
                            // 写真削除
                            if selectedImage != nil || (!isImageDeleted && originalExpense.imageFileName != nil) {
                                Divider().padding(.leading)
                                Button("写真を削除") {
                                    withAnimation {
                                        isImageDeleted = true
                                        selectedImage = nil
                                        selectedPhotoItem = nil
                                    }
                                }
                                .foregroundColor(.red)
                                .padding()
                            }
                        }
                        // ★ ここも半透明カード
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        // MARK: - メモ
                        TextField("メモ", text: $memo)
                            .padding()
                            .foregroundColor(appData.theme.textColor)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .padding(.horizontal)
                            .focused($focusedField, equals: .memo)
                        
                        // MARK: - 支出削除ボタン
                        Button(role: .destructive) {
                            if let idx = appData.expenses.firstIndex(where: { $0.id == originalExpense.id }) {
                                appData.deleteExpenses(at: IndexSet(integer: idx))
                            }
                            dismiss()
                        } label: {
                            Text("この支出を削除")
                                .foregroundColor(.red)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                        }
                        .padding(.top)
                        
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top)
                }
                .scrollContentBackground(.hidden)
                
                // 画面下部の保存ボタン
                VStack {
                    Spacer()
                    Button {
                        save()
                    } label: {
                        Text("変更を保存")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .background(Color.accentColor)
                            .clipShape(Capsule())
                            .shadow(radius: 5)
                    }
                    .padding()
                }
            }
            .navigationTitle("支出を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完了") { focusedField = nil }
                }
            }
            .sheet(isPresented: $showCategorySheet) {
                CategorySelectSheet(selectedID: $selectedLabelID)
                    .environmentObject(appData)
                    .presentationDetents([.medium])
            }
            .onAppear {
                if let f = originalExpense.imageFileName {
                    selectedImage = appData.loadExpenseImage(fileName: f)
                }
            }
            .task(id: selectedPhotoItem) {
                guard let item = selectedPhotoItem else { return }
                if let data = try? await item.loadTransferable(type: Data.self),
                   let i = UIImage(data: data) {
                    await MainActor.run {
                        selectedImage = i
                        isImageDeleted = false
                    }
                }
            }
        }
    }
    
    private func save() {
        guard let amount = Int(amountText.filter { $0.isNumber }) else { return }
        var updated = originalExpense
        updated.title      = title
        updated.amount     = amount
        updated.date       = date
        updated.labelTagID = selectedLabelID
        updated.memo       = memo
        updated.eventID    = isOshi ? selectedEventID : nil
        updated.isOshi     = isOshi
        
        appData.updateExpense(updated, newImage: selectedImage, isImageDeleted: isImageDeleted)
        HapticManager.shared.success()
        dismiss()
    }
}
