import SwiftUI
import PhotosUI

struct EditIncomeSheet: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    
    let originalIncome: Income
    
    @State private var title: String
    @State private var amountText: String
    @State private var date: Date
    @State private var memo: String
    
    // 写真編集用
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedImage: UIImage? = nil
    @State private var isImageDeleted: Bool = false
    
    @FocusState private var focusedField: Field?
    private enum Field { case title, amount, memo }
    
    init(income: Income) {
        self.originalIncome = income
        _title      = State(initialValue: income.title)
        _amountText = State(initialValue: String(income.amount))
        _date       = State(initialValue: income.date)
        _memo       = State(initialValue: income.memo)
    }
    
    var body: some View {
        NavigationStack {
            AppBackgroundView {
                ScrollView {
                    VStack(spacing: 20) {
                        // 金額 & タイトル
                        VStack(spacing: 0) {
                            HStack {
                                Text("¥").font(.title2).foregroundColor(.secondary)
                                
                                TextField("0", text: $amountText)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 44, weight: .bold, design: .rounded))
                                    .foregroundColor(appData.incomeColor)
                                    .focused($focusedField, equals: .amount)
                            }
                            .padding()
                            
                            Divider().padding(.leading)
                            
                            TextField("タイトル", text: $title)
                                .font(.body)
                                .padding()
                                .focused($focusedField, equals: .title)
                                .foregroundColor(appData.theme.textColor)
                        }
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        // 日付
                        VStack {
                            DatePicker("日付",
                                       selection: $date,
                                       displayedComponents: .date)
                                .environment(\.locale, Locale(identifier: "ja_JP"))
                                .padding()
                                .colorScheme(.light)
                        }
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        // 写真 & メモ
                        VStack(spacing: 0) {
                            // 写真
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                HStack {
                                    Text("写真").foregroundColor(appData.theme.textColor)
                                    Spacer()
                                    if let image = selectedImage {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 40, height: 40)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.2), lineWidth: 1))
                                    } else if !isImageDeleted && originalIncome.imageFileName != nil {
                                        Image(systemName: "photo").foregroundColor(.secondary)
                                    } else {
                                        Image(systemName: "camera").foregroundColor(.secondary)
                                    }
                                }
                                .padding()
                            }
                            
                            if selectedImage != nil || (!isImageDeleted && originalIncome.imageFileName != nil) {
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
                            
                            Divider().padding(.leading)
                            
                            // メモ
                            TextField("メモ", text: $memo)
                                .padding()
                                .focused($focusedField, equals: .memo)
                                .foregroundColor(appData.theme.textColor)
                        }
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        // 削除ボタン
                        Button(role: .destructive) {
                            if let idx = appData.incomes.firstIndex(where: { $0.id == originalIncome.id }) {
                                appData.deleteIncomes(at: IndexSet(integer: idx))
                            }
                            dismiss()
                        } label: {
                            Text("この収入を削除")
                                .foregroundColor(.red)
                                .padding()
                                .background(.ultraThinMaterial)
                                .clipShape(Capsule())
                        }
                        .padding(.top)
                        
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top)
                }
                .scrollContentBackground(.hidden)
                
                // 保存ボタン
                VStack {
                    Spacer()
                    Button { save() } label: {
                        Text("変更を保存")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .background(appData.incomeColor)
                            .clipShape(Capsule())
                            .shadow(radius: 5)
                    }
                    .padding()
                }
            }
            .navigationTitle("収入を編集")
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
            .onAppear {
                if let file = originalIncome.imageFileName,
                   let img = appData.loadIncomeImage(fileName: file) {
                    selectedImage = img
                }
            }
            .task(id: selectedPhotoItem) {
                guard let item = selectedPhotoItem else { return }
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    await MainActor.run {
                        selectedImage = img
                        isImageDeleted = false
                    }
                }
            }
        }
    }
    
    private func save() {
        guard let amount = Int(amountText.filter { $0.isNumber }) else { return }
        
        var updated = originalIncome
        updated.title = title
        updated.amount = amount
        updated.date = date
        updated.memo = memo
        
        appData.updateIncome(
            updated,
            newImage: selectedImage,
            isImageDeleted: isImageDeleted
        )
        
        HapticManager.shared.success()
        dismiss()
    }
}
