import SwiftUI

struct BudgetSettingsView: View {
    @EnvironmentObject private var appData: AppData
    @State private var monthlyBudgetText: String = ""
    @State private var labelBudgetTexts: [UUID: String] = [:]

    var body: some View {
        AppBackgroundView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // 月の合計予算
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "yensign.circle.fill").foregroundColor(.orange)
                            Text("月の合計予算").font(.headline)
                        }
                        
                        TextField("例：200000", text: $monthlyBudgetText)
                            .keyboardType(.numberPad)
                            .padding(10)
                            .background(Color.white.opacity(0.3))
                            .cornerRadius(8)
                            .onChange(of: monthlyBudgetText) { _, newValue in
                                let digits = newValue.filter { $0.isNumber }
                                appData.budget.monthlyTotal = digits.isEmpty ? nil : Int(digits)
                                appData.save()
                            }
                        
                        Text("現在の設定：\(appData.budget.monthlyTotal.map { "¥\(NumberFormatter.yenString(from: $0))" } ?? "未設定")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    // カテゴリごとの予算
                    VStack(alignment: .leading, spacing: 8) {
                        Text("カテゴリごとの予算").font(.headline)
                        
                        ForEach(appData.labels) { label in
                            HStack {
                                Text(label.emoji)
                                Text(label.name).lineLimit(1)
                                Spacer()
                                TextField("¥0", text: Binding(
                                    get: { labelBudgetTexts[label.id] ?? (appData.budget.perLabel[label.id].map(String.init) ?? "") },
                                    set: { val in
                                        labelBudgetTexts[label.id] = val
                                        let d = val.filter { $0.isNumber }
                                        if d.isEmpty {
                                            appData.budget.perLabel.removeValue(forKey: label.id)
                                        } else {
                                            appData.budget.perLabel[label.id] = Int(d)
                                        }
                                        appData.save()
                                    }
                                ))
                                .keyboardType(.numberPad)
                                .frame(width: 100)
                                .padding(6)
                                .background(Color.white.opacity(0.3))
                                .cornerRadius(6)
                            }
                            Divider()
                        }
                    }
                    .padding()
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding()
            }
            .scrollContentBackground(.hidden)
            .background(Color.clear)
        }
        .navigationTitle("予算設定")
        .onAppear {
            if let total = appData.budget.monthlyTotal { monthlyBudgetText = String(total) }
            for l in appData.labels {
                if let v = appData.budget.perLabel[l.id] { labelBudgetTexts[l.id] = String(v) }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完了") { UIApplication.shared.endEditing() }
            }
        }
    }
}
