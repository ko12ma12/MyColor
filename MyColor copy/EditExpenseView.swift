import SwiftUI
import PhotosUI

struct EditExpenseView: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    let originalExpense: Expense
    
    @State private var title: String; @State private var amountText: String; @State private var date: Date; @State private var selectedLabelID: UUID?; @State private var memo: String; @State private var selectedEventID: UUID?; @State private var isOshi: Bool
    @State private var selectedPhotoItem: PhotosPickerItem? = nil; @State private var selectedImage: UIImage? = nil; @State private var isImageDeleted = false
    @State private var showCategorySheet = false; @FocusState private var focusedField: Field?; private enum Field { case title, amount, memo }

    init(expense: Expense) {
        originalExpense = expense
        _title = State(initialValue: expense.title); _amountText = State(initialValue: String(expense.amount)); _date = State(initialValue: expense.date); _selectedLabelID = State(initialValue: expense.labelTagID); _memo = State(initialValue: expense.memo); _selectedEventID = State(initialValue: expense.eventID); _isOshi = State(initialValue: expense.isOshi)
    }

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                ScrollView {
                    VStack(spacing: 20) {
                        
                        HStack(spacing: 12) {
                            Button { withAnimation { isOshi = false } } label: { VStack { Image(systemName: "cart.fill"); Text("通常支出").font(.caption.bold()) }.frame(maxWidth: .infinity).padding(.vertical, 16).background(isOshi ? Color.secondary.opacity(0.1) : Color.accentColor.opacity(0.15)).foregroundColor(isOshi ? .secondary : .accentColor).clipShape(RoundedRectangle(cornerRadius: 16)) }
                            Button { withAnimation { isOshi = true } } label: { VStack { Image(systemName: "sparkles"); Text("推し活").font(.caption.bold()) }.frame(maxWidth: .infinity).padding(.vertical, 16).background(isOshi ? Color.pink.opacity(0.15) : Color.secondary.opacity(0.1)).foregroundColor(isOshi ? .pink : .secondary).clipShape(RoundedRectangle(cornerRadius: 16)) }
                        }.padding(.horizontal)
                        
                        VStack(spacing: 0) {
                            HStack { Text("¥").font(.title2).foregroundColor(.secondary); TextField("0", text: $amountText).keyboardType(.numberPad).font(.system(size: 44, weight: .bold, design: .rounded)).foregroundColor(isOshi ? .pink : .primary).focused($focusedField, equals: .amount) }.padding()
                            Divider().padding(.leading)
                            TextField("タイトル", text: $title).padding().focused($focusedField, equals: .title).submitLabel(.done)
                        }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        
                        VStack(spacing: 0) {
                            Button { showCategorySheet = true; } label: { HStack { Text("カテゴリ"); Spacer(); Text(selectedLabelID == nil ? "未選択" : appData.labels.first(where: {$0.id == selectedLabelID})?.name ?? "").foregroundColor(.secondary); Image(systemName: "chevron.right").foregroundColor(.secondary) }.padding() }
                            Divider().padding(.leading)
                            DatePicker("日付", selection: $date, displayedComponents: .date).padding().environment(\.locale, Locale(identifier: "ja_JP"))
                            if isOshi { Divider().padding(.leading); HStack { Text("イベント"); Spacer(); Picker("", selection: $selectedEventID) { Text("なし").tag(UUID?.none); ForEach(appData.events) { e in Text(e.title).tag(Optional(e.id)) } }.tint(.secondary) }.padding() }
                            Divider().padding(.leading)
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) { HStack { Text("写真"); Spacer(); if selectedImage != nil || (!isImageDeleted && originalExpense.imageFileName != nil) { Image(systemName: "checkmark.circle.fill") } else { Image(systemName: "camera") } }.padding() }
                            if selectedImage != nil || (!isImageDeleted && originalExpense.imageFileName != nil) { Divider().padding(.leading); Button("写真を削除") { isImageDeleted = true; selectedImage = nil; selectedPhotoItem = nil }.foregroundColor(.red).padding() }
                        }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        
                        TextField("メモ", text: $memo).padding().background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        Button(role: .destructive) { if let idx = appData.expenses.firstIndex(where: { $0.id == originalExpense.id }) { appData.deleteExpenses(at: IndexSet(integer: idx)) }; dismiss() } label: { Text("この支出を削除").foregroundColor(.red) }.padding()
                        Color.clear.frame(height: 100)
                    }.padding(.top)
                }
                VStack { Spacer(); Button { save() } label: { Text("変更を保存").font(.headline).frame(maxWidth: .infinity).padding().foregroundColor(.white).background(Color.accentColor).clipShape(Capsule()).shadow(radius: 5) }.padding() }
            }
            .navigationTitle("支出を編集").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } } }
            .sheet(isPresented: $showCategorySheet) { CategorySelectSheet(selectedID: $selectedLabelID).environmentObject(appData).presentationDetents([.medium]) }
            .onAppear { if let f = originalExpense.imageFileName { selectedImage = appData.loadExpenseImage(fileName: f) } }
            .onChange(of: selectedPhotoItem) { _, item in Task { if let d = try? await item?.loadTransferable(type: Data.self), let i = UIImage(data: d) { await MainActor.run { selectedImage = i; isImageDeleted = false } } } }
        }
    }
    
    private func save() {
        guard let amount = Int(amountText.filter { $0.isNumber }) else { return }
        var updated = originalExpense
        updated.title = title; updated.amount = amount; updated.date = date; updated.labelTagID = selectedLabelID; updated.memo = memo; updated.eventID = isOshi ? selectedEventID : nil; updated.isOshi = isOshi
        
        if isImageDeleted && selectedImage == nil {
            if updated.imageFileName != nil {
                if let idx = appData.expenses.firstIndex(where: {$0.id == updated.id}) {
                    appData.deleteExpenses(at: IndexSet(integer: idx))
                    appData.addExpense(title: title, amount: amount, date: date, label: appData.labels.first(where: {$0.id == selectedLabelID}), memo: memo, eventID: updated.eventID, image: nil, isOshi: isOshi)
                }
            }
        } else {
            appData.updateExpense(updated, newImage: selectedImage)
        }
        HapticManager.shared.success(); dismiss()
    }
}
