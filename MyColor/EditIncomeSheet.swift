import SwiftUI

struct EditIncomeSheet: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    let originalIncome: Income
    @State private var title: String; @State private var amountText: String; @State private var date: Date; @State private var memo: String

    init(income: Income) {
        originalIncome = income
        _title = State(initialValue: income.title); _amountText = State(initialValue: String(income.amount)); _date = State(initialValue: income.date); _memo = State(initialValue: income.memo)
    }

    var body: some View {
        NavigationStack {
            AppBackgroundView {
                ScrollView {
                    VStack(spacing: 20) {
                        VStack(spacing: 0) {
                            HStack { Text("¥").font(.title2).foregroundColor(.secondary); TextField("0", text: $amountText).keyboardType(.numberPad).font(.system(size: 44, weight: .bold, design: .rounded)).foregroundColor(appData.incomeColor) }.padding()
                            Divider().padding(.leading)
                            TextField("タイトル", text: $title).padding()
                        }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        
                        VStack { DatePicker("日付", selection: $date, displayedComponents: .date).padding().environment(\.locale, Locale(identifier: "ja_JP")) }.background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        
                        TextField("メモ", text: $memo).padding().background(Color(uiColor: .secondarySystemGroupedBackground)).clipShape(RoundedRectangle(cornerRadius: 16)).padding(.horizontal)
                        Button(role: .destructive) { if let idx = appData.incomes.firstIndex(where: { $0.id == originalIncome.id }) { appData.deleteIncomes(at: IndexSet(integer: idx)) }; dismiss() } label: { Text("この収入を削除").foregroundColor(.red) }.padding()
                        Color.clear.frame(height: 100)
                    }.padding(.top)
                }
                VStack { Spacer(); Button { guard let amount = Int(amountText.filter { $0.isNumber }) else { return }; var updated = originalIncome; updated.title = title; updated.amount = amount; updated.date = date; updated.memo = memo; appData.updateIncome(updated); HapticManager.shared.success(); dismiss() } label: { Text("変更を保存").font(.headline).frame(maxWidth: .infinity).padding().foregroundColor(.white).background(appData.incomeColor).clipShape(Capsule()).shadow(radius: 5) }.padding() }
            }
            .navigationTitle("収入を編集").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("閉じる") { dismiss() } } }
        }
    }
}
