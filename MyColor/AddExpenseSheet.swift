import SwiftUI
import PhotosUI

struct AddExpenseSheet: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    let initialDate: Date
    @State private var title = ""; @State private var amountText = ""; @State private var date: Date
    @State private var selectedLabelID: UUID?; @State private var memo = ""; @State private var selectedEventID: UUID? = nil
    @State private var isOshi = false; @State private var selectedPhotoItem: PhotosPickerItem? = nil; @State private var selectedImage: UIImage? = nil
    @FocusState private var focusedField: Field?; @State private var currentDetent: PresentationDetent = .medium
    @State private var showCategorySheet = false
    private enum Field { case title, amount, memo }

    init(initialDate: Date) { self.initialDate = initialDate; _date = State(initialValue: initialDate) }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        HStack(spacing: 12) {
                            Button { withAnimation { isOshi = false }; HapticManager.shared.selection() } label: { VStack { Image(systemName: "cart.fill").font(.title2); Text("通常支出").font(.caption.bold()) }.frame(maxWidth: .infinity).padding(.vertical, 16).background(isOshi ? Color.secondary.opacity(0.1) : Color.accentColor.opacity(0.15)).foregroundColor(isOshi ? .secondary : .accentColor).clipShape(RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(isOshi ? Color.clear : Color.accentColor, lineWidth: 2)) }.buttonStyle(ScaleButtonStyle())
                            Button { withAnimation { isOshi = true }; HapticManager.shared.selection() } label: { VStack { Image(systemName: "sparkles").font(.title2); Text("推し活").font(.caption.bold()) }.frame(maxWidth: .infinity).padding(.vertical, 16).background(isOshi ? Color.pink.opacity(0.15) : Color.secondary.opacity(0.1)).foregroundColor(isOshi ? .pink : .secondary).clipShape(RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(isOshi ? Color.pink : Color.clear, lineWidth: 2)) }.buttonStyle(ScaleButtonStyle())
                        }.padding(.horizontal)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("クイック入力 (履歴)").font(.caption).foregroundColor(.secondary).padding(.horizontal)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    if let last = appData.expenses.last { QuickInputButton(icon: "clock.arrow.circlepath", label: "前回", subLabel: "¥\(last.amount)", color: .blue) { apply(last) } }
                                    ForEach(getRecent()) { e in let l = appData.labels.first(where: {$0.id == e.labelTagID}); QuickInputButton(icon: l?.emoji ?? (e.isOshi ? "✨" : "💸"), label: e.title.isEmpty ? (l?.name ?? "無題") : e.title, subLabel: "¥\(e.amount)", color: .gray) { apply(e) } }
                                }.padding(.horizontal)
                            }
                        }
                        
                        VStack(spacing: 0) {
                            HStack(alignment: .firstTextBaseline) { Text("¥").font(.title2).foregroundColor(.secondary); TextField("0", text: $amountText).keyboardType(.numberPad).font(.system(size: 44, weight: .bold, design: .rounded)).foregroundColor(isOshi ? .pink : .primary).focused($focusedField, equals: .amount) }.padding()
                            Divider().padding(.leading)
                            TextField("タイトル", text: $title).font(.body).padding().focused($focusedField, equals: .title)
                        }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        
                        VStack(spacing: 0) {
                            Button { showCategorySheet = true; HapticManager.shared.light() } label: { HStack { Text("カテゴリ"); Spacer(); if let id = selectedLabelID, let l = appData.labels.first(where: {$0.id == id}) { HStack { Text(l.emoji); Text(l.name) }.foregroundColor(.primary) } else { Text("未選択").foregroundColor(.secondary) }; Image(systemName: "chevron.right").foregroundColor(.secondary) }.padding() }
                            Divider().padding(.leading)
                            DatePicker("日付", selection: $date, displayedComponents: .date).environment(\.locale, Locale(identifier: "ja_JP")).padding()
                            if isOshi && !appData.events.isEmpty { Divider().padding(.leading); HStack { Text("イベント紐付け"); Spacer(); Picker("", selection: $selectedEventID) { Text("なし").tag(UUID?.none); ForEach(appData.events) { e in Text(e.title).tag(Optional(e.id)) } }.tint(.secondary) }.padding() }
                            Divider().padding(.leading)
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) { HStack { Text("写真を追加"); Spacer(); if let img = selectedImage { Image(uiImage: img).resizable().scaledToFill().frame(width: 40, height: 40).clipShape(RoundedRectangle(cornerRadius: 6)) } else { Image(systemName: "camera").foregroundColor(.secondary) } }.padding() }
                            .onChange(of: selectedPhotoItem) { _, item in Task { if let d = try? await item?.loadTransferable(type: Data.self), let i = UIImage(data: d) { await MainActor.run { selectedImage = i } } } }
                            if selectedImage != nil { Divider().padding(.leading); Button("写真を削除") { withAnimation { selectedImage = nil; selectedPhotoItem = nil } }.foregroundColor(.red).padding() }
                        }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        
                        VStack { TextField("メモ", text: $memo).focused($focusedField, equals: .memo).padding() }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        Color.clear.frame(height: 100)
                    }.padding(.top)
                }
                VStack { Spacer(); Button { save() } label: { Text("保存する").font(.headline).frame(maxWidth: .infinity).padding().foregroundColor(.white).background(isValid ? (isOshi ? Color.pink : Color.accentColor) : Color.gray.opacity(0.3)).clipShape(Capsule()) }.disabled(!isValid).padding() }
            }
            .navigationTitle("支出を追加").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } }; ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完了") { focusedField = nil } } }
            .sheet(isPresented: $showCategorySheet) { CategorySelectSheet(selectedID: $selectedLabelID) { l in if l.isOshi { withAnimation { isOshi = true } } }.environmentObject(appData).presentationDetents([.medium]) }
        }
        .presentationDetents([.medium, .large], selection: $currentDetent)
        .onChange(of: focusedField) { _, val in if val != nil { currentDetent = .large } }
    }
    private func getRecent() -> [Expense] { var u: [Expense] = []; var s = Set<String>(); for e in appData.expenses.reversed() { let k = "\(e.title)-\(e.amount)"; if !s.contains(k) { s.insert(k); u.append(e) }; if u.count >= 5 { break } }; return u }
    private var isValid: Bool { Int(amountText.filter { $0.isNumber }) != nil }
    private func save() { guard let a = Int(amountText.filter { $0.isNumber }), a > 0 else { return }; let l = appData.labels.first { $0.id == selectedLabelID }; appData.addExpense(title: title, amount: a, date: date, label: l, memo: memo, eventID: isOshi ? selectedEventID : nil, image: selectedImage, isOshi: isOshi); HapticManager.shared.success(); dismiss() }
    private func apply(_ e: Expense) { HapticManager.shared.light(); title = e.title; amountText = String(e.amount); selectedLabelID = e.labelTagID; memo = e.memo; selectedEventID = e.eventID; isOshi = e.isOshi; currentDetent = .large }
}

struct QuickInputButton: View {
    let icon: String; let label: String; let subLabel: String; let color: Color; let action: () -> Void
    var body: some View { Button(action: action) { VStack(spacing: 6) { if icon.count == 1 { Text(icon).font(.title2) } else { Image(systemName: icon).font(.title2).foregroundColor(color) }; VStack(spacing: 2) { Text(label).font(.caption2).fontWeight(.bold).lineLimit(1).foregroundColor(.primary); Text(subLabel).font(.caption2).foregroundColor(.secondary) } }.frame(width: 80, height: 70).background(Color(uiColor: .secondarySystemGroupedBackground)).cornerRadius(12).shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1) } }
}
