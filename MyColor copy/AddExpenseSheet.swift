import SwiftUI
import PhotosUI

struct AddExpenseSheet: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    let initialDate: Date

    @State private var title = ""
    @State private var amountText = ""
    @State private var date: Date
    @State private var selectedLabelID: UUID?
    @State private var memo = ""
    @State private var selectedEventID: UUID? = nil
    @State private var isOshi = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedImage: UIImage? = nil
    @FocusState private var focusedField: Field?
    @State private var currentDetent: PresentationDetent = .medium
    
    @State private var showCategorySheet = false

    private enum Field { case title, amount, memo }

    init(initialDate: Date) {
        self.initialDate = initialDate
        _date = State(initialValue: initialDate)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        oshiToggleSection
                        quickInputSection
                        amountTitleInputSection
                        detailsInputSection
                        memoSection
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top)
                }
                
                saveButtonSection
            }
            .navigationTitle("支出を追加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完了") { focusedField = nil } }
            }
            .sheet(isPresented: $showCategorySheet) {
                CategorySelectSheet(selectedID: $selectedLabelID) { label in
                    if label.isOshi { withAnimation { isOshi = true } }
                }
                .environmentObject(appData)
                .presentationDetents([.medium])
            }
        }
        .presentationDetents([.medium, .large], selection: $currentDetent)
        .onChange(of: focusedField) { _, newValue in if newValue != nil { currentDetent = .large } }
    }
    
    // MARK: - Subviews
    private var oshiToggleSection: some View {
        HStack(spacing: 12) {
            Button { withAnimation(.spring(response: 0.3)) { isOshi = false }; HapticManager.shared.selection() } label: {
                VStack(spacing: 4) { Image(systemName: "cart.fill").font(.title2); Text("通常支出").font(.caption).bold() }
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(isOshi ? Color.secondary.opacity(0.1) : Color.accentColor.opacity(0.15))
                    .foregroundColor(isOshi ? .secondary : .accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(isOshi ? Color.clear : Color.accentColor, lineWidth: 2))
            }.buttonStyle(ScaleButtonStyle())
            
            Button { withAnimation(.spring(response: 0.3)) { isOshi = true }; HapticManager.shared.selection() } label: {
                VStack(spacing: 4) { Image(systemName: "sparkles").font(.title2); Text("推し活").font(.caption).bold() }
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(isOshi ? Color.pink.opacity(0.15) : Color.secondary.opacity(0.1))
                    .foregroundColor(isOshi ? .pink : .secondary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(isOshi ? Color.pink : Color.clear, lineWidth: 2))
            }.buttonStyle(ScaleButtonStyle())
        }.padding(.horizontal)
    }
    
    private var quickInputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("クイック入力 (履歴)").font(.caption).foregroundColor(.secondary).padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if let last = appData.expenses.last {
                        QuickInputButton(icon: "clock.arrow.circlepath", label: "前回", subLabel: "¥\(last.amount)", color: .blue) { applyExpense(last) }
                    }
                    let recentHistory = getRecentUniqueExpenses()
                    ForEach(recentHistory) { expense in
                        let label = appData.labels.first(where: { $0.id == expense.labelTagID })
                        QuickInputButton(
                            icon: label?.emoji ?? (expense.isOshi ? "✨" : "💸"),
                            label: expense.title.isEmpty ? (label?.name ?? "無題") : expense.title,
                            subLabel: "¥\(expense.amount)",
                            color: .gray
                        ) { applyExpense(expense) }
                    }
                }.padding(.horizontal)
            }
        }
    }
    
    private func getRecentUniqueExpenses() -> [Expense] {
        var uniques: [Expense] = []
        var seen = Set<String>()
        for expense in appData.expenses.reversed() {
            let key = "\(expense.title)-\(expense.amount)"
            if !seen.contains(key) { seen.insert(key); uniques.append(expense) }
            if uniques.count >= 5 { break }
        }
        return uniques
    }
    
    private var amountTitleInputSection: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("¥").font(.title2).foregroundColor(.secondary)
                TextField("0", text: $amountText).keyboardType(.numberPad).font(.system(size: 44, weight: .bold, design: .rounded)).foregroundColor(isOshi ? .pink : .primary).focused($focusedField, equals: .amount)
            }.padding()
            Divider().padding(.leading)
            TextField("タイトル (例: グッズ、ランチ)", text: $title).font(.body).padding().focused($focusedField, equals: .title).submitLabel(.done)
        }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
    }
    
    private var detailsInputSection: some View {
        VStack(spacing: 0) {
            Button { showCategorySheet = true; HapticManager.shared.light() } label: {
                HStack {
                    Text("カテゴリ"); Spacer()
                    if let id = selectedLabelID, let label = appData.labels.first(where: { $0.id == id }) { HStack { Text(label.emoji); Text(label.name) }.foregroundColor(.primary) } else { Text("未選択").foregroundColor(.secondary) }
                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                }.padding()
            }
            Divider().padding(.leading)
            DatePicker("日付", selection: $date, displayedComponents: .date).environment(\.locale, Locale(identifier: "ja_JP")).padding()
            if isOshi && !appData.events.isEmpty {
                Divider().padding(.leading)
                HStack { Text("イベント紐付け"); Spacer(); Picker("", selection: $selectedEventID) { Text("なし").tag(UUID?.none); ForEach(appData.events) { e in Text(e.title).tag(Optional(e.id)) } }.tint(.secondary) }.padding()
            }
            Divider().padding(.leading)
            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                HStack { Text("写真を追加"); Spacer(); if let img = selectedImage { Image(uiImage: img).resizable().scaledToFill().frame(width: 40, height: 40).clipShape(RoundedRectangle(cornerRadius: 6)) } else { Image(systemName: "camera").foregroundColor(.secondary) } }.padding()
            }
            .onChange(of: selectedPhotoItem) { _, item in Task { if let d = try? await item?.loadTransferable(type: Data.self), let i = UIImage(data: d) { await MainActor.run { selectedImage = i } } } }
            if selectedImage != nil { Divider().padding(.leading); Button("写真を削除") { withAnimation { selectedImage = nil; selectedPhotoItem = nil } }.foregroundColor(.red).padding() }
        }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
    }
    
    private var memoSection: some View {
        VStack { TextField("メモ (任意)", text: $memo).focused($focusedField, equals: .memo).padding() }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
    }
    
    private var saveButtonSection: some View {
        VStack { Spacer(); Button { save() } label: { Text("保存する").font(.headline).frame(maxWidth: .infinity).padding().foregroundColor(.white).background(isValid ? (isOshi ? Color.pink : Color.accentColor) : Color.gray.opacity(0.3)).clipShape(Capsule()).shadow(color: (isOshi ? Color.pink : Color.accentColor).opacity(0.3), radius: 10, x: 0, y: 5) }.disabled(!isValid).padding(.horizontal).padding(.bottom) }
    }
    
    private var isValid: Bool { Int(amountText.filter { $0.isNumber }) != nil }
    private func save() {
        guard let amount = Int(amountText.filter { $0.isNumber }), amount > 0 else { return }
        let label = appData.labels.first { $0.id == selectedLabelID }
        appData.addExpense(title: title, amount: amount, date: date, label: label, memo: memo, eventID: isOshi ? selectedEventID : nil, image: selectedImage, isOshi: isOshi)
        HapticManager.shared.success()
        title = ""; amountText = ""; memo = ""; focusedField = nil; selectedEventID = nil; selectedImage = nil; selectedPhotoItem = nil; dismiss()
    }
    private func applyExpense(_ l: Expense) { HapticManager.shared.light(); title = l.title; amountText = String(l.amount); selectedLabelID = l.labelTagID; memo = l.memo; selectedEventID = l.eventID; isOshi = l.isOshi; currentDetent = .large }
}

// MARK: - 共通ボタン定義
struct QuickInputButton: View {
    let icon: String, label: String, subLabel: String, color: Color, action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                if icon.count == 1 { Text(icon).font(.title2) } else { Image(systemName: icon).font(.title2).foregroundColor(color) }
                VStack(spacing: 2) { Text(label).font(.caption2).fontWeight(.bold).lineLimit(1).foregroundColor(.primary); Text(subLabel).font(.caption2).foregroundColor(.secondary) }
            }
            .frame(width: 80, height: 70).background(Color(uiColor: .secondarySystemGroupedBackground)).cornerRadius(12).shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        }
    }
}
