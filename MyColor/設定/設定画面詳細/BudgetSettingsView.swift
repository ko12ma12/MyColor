import SwiftUI

struct BudgetSettingsView: View {
    @EnvironmentObject private var appData: AppData
    @State private var monthlyBudgetText = ""; @State private var labelBudgetTexts: [UUID: String] = [:]
    var body: some View {
        AppBackgroundView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack { Image(systemName: "yensign.circle.fill").foregroundColor(.orange); Text("月の合計予算").font(.headline) }
                        TextField("例：200000", text: $monthlyBudgetText).keyboardType(.numberPad).padding(10).background(Color.white.opacity(0.3)).cornerRadius(8)
                            .onChange(of: monthlyBudgetText) { _, v in let d = v.filter { $0.isNumber }; appData.budget.monthlyTotal = d.isEmpty ? nil : Int(d); appData.save() }
                        Text("現在: \(appData.budget.monthlyTotal.map { "¥\(NumberFormatter.yenString(from: $0))" } ?? "未設定")").font(.caption).foregroundColor(.secondary)
                    }.padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                    VStack(alignment: .leading, spacing: 8) {
                        Text("カテゴリごとの予算").font(.headline)
                        ForEach(appData.labels) { l in
                            HStack { Text(l.emoji); Text(l.name).lineLimit(1); Spacer(); TextField("¥0", text: Binding(get: { labelBudgetTexts[l.id] ?? (appData.budget.perLabel[l.id].map(String.init) ?? "") }, set: { v in labelBudgetTexts[l.id]=v; let d = v.filter { $0.isNumber }; if d.isEmpty { appData.budget.perLabel.removeValue(forKey: l.id) } else { appData.budget.perLabel[l.id] = Int(d) }; appData.save() })).keyboardType(.numberPad).frame(width: 100).padding(6).background(Color.white.opacity(0.3)).cornerRadius(6) }
                            Divider()
                        }
                    }.padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                }.padding()
            }.scrollContentBackground(.hidden).background(Color.clear)
        }.navigationTitle("予算設定").onAppear { if let t = appData.budget.monthlyTotal { monthlyBudgetText = String(t) }; for l in appData.labels { if let v = appData.budget.perLabel[l.id] { labelBudgetTexts[l.id] = String(v) } } }.toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完了") { UIApplication.shared.endEditing() } } }
    }
}
