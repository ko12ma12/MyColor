import SwiftUI

struct AddIncomeSheet: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    let initialDate: Date

    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var date: Date
    @State private var memo: String = ""
    @State private var currentDetent: PresentationDetent = .medium
    @FocusState private var focusedField: Field?
    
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
                        VStack(spacing: 0) {
                            HStack(alignment: .firstTextBaseline) {
                                Text("¥").font(.title2).foregroundColor(.secondary)
                                TextField("0", text: $amountText)
                                    .keyboardType(.numberPad)
                                    .font(.system(size: 44, weight: .bold, design: .rounded))
                                    .foregroundColor(appData.incomeColor)
                                    .focused($focusedField, equals: .amount)
                            }.padding()
                            Divider().padding(.leading)
                            TextField("タイトル (例: 給料、お小遣い)", text: $title)
                                .font(.body)
                                .padding()
                                .focused($focusedField, equals: .title)
                                .submitLabel(.done)
                        }
                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        VStack(spacing: 0) {
                            DatePicker("日付", selection: $date, displayedComponents: .date)
                                .environment(\.locale, Locale(identifier: "ja_JP"))
                                .padding()
                        }
                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        VStack {
                            TextField("メモ (任意)", text: $memo)
                                .focused($focusedField, equals: .memo)
                                .padding()
                        }
                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top)
                }
                
                VStack {
                    Spacer()
                    Button { save() } label: {
                        Text("保存する").font(.headline).frame(maxWidth: .infinity).padding().foregroundColor(.white)
                            .background(isValid ? appData.incomeColor : Color.gray.opacity(0.3))
                            .clipShape(Capsule())
                            .shadow(color: appData.incomeColor.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    .disabled(!isValid)
                    .padding(.horizontal)
                    .padding(.bottom)
                }
            }
            .navigationTitle("収入を追加").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完了") { focusedField = nil } }
            }
        }
        .presentationDetents([.medium, .large], selection: $currentDetent)
        .onChange(of: focusedField) { _, newValue in if newValue != nil { currentDetent = .large } }
    }

    private var isValid: Bool { Int(amountText.filter { $0.isNumber }) != nil }
    
    private func save() {
        guard let amount = Int(amountText.filter { $0.isNumber }), amount > 0 else { return }
        appData.addIncome(title: title.trimmingCharacters(in: .whitespacesAndNewlines), amount: amount, date: date, memo: memo.trimmingCharacters(in: .whitespacesAndNewlines))
        HapticManager.shared.success()
        dismiss()
    }
}
