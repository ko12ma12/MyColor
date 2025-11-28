import SwiftUI

struct LabelEditView: View {
    @EnvironmentObject private var appData: AppData
    @State private var isShowingEditSheet = false
    @State private var labelToEdit: LabelTag?
    @State private var incomeColorHex: String = ""

    var body: some View {
        AppBackgroundView {
            List {
                // 収入カラー設定
                Section("収入・貯蓄のカラー") {
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Image(systemName: "banknote.fill").foregroundColor(appData.incomeColor).frame(width: 30)
                            Text("現在の収入カラー").font(.headline)
                            Spacer()
                            Circle().fill(appData.incomeColor).frame(width: 30, height: 30)
                        }
                        // PreciseColorPicker は後続のファイルで定義されます
                        // 一時的にプレースホルダを使用
                        Color.clear.frame(height: 300) // Placeholder
                        
                        // PreciseColorPicker(selectedColorHex: $incomeColorHex).frame(height: 340)
                        //     .onChange(of: incomeColorHex) { _, newHex in appData.incomeColorHex = newHex; appData.save() }
                    }
                }.listRowBackground(Rectangle().fill(.thinMaterial))

                // カテゴリ編集
                Section(header: Text("支出カテゴリ")) {
                    ForEach(appData.labels) { label in
                        HStack(spacing: 16) {
                            Text(label.emoji).font(.system(size: 24)).frame(width: 40, height: 40).background(label.color.opacity(0.15)).clipShape(Circle())
                            VStack(alignment: .leading) {
                                Text(label.name).font(.headline)
                                HStack(spacing: 4) {
                                    if label.isOshi { Text("推し活").font(.caption2).padding(.horizontal, 6).padding(.vertical, 2).background(Color.pink.opacity(0.1)).foregroundColor(.pink).clipShape(Capsule()) }
                                    Text("\(appData.expenses.filter { $0.labelTagID == label.id }.count)件").font(.caption2).foregroundColor(.secondary)
                                }
                            }
                            Spacer(); Image(systemName: "chevron.right").foregroundColor(.secondary)
                        }
                        .contentShape(Rectangle()).onTapGesture { labelToEdit = label; isShowingEditSheet = true }
                    }.onDelete { idx in withAnimation { appData.deleteLabels(at: idx); HapticManager.shared.medium() } }.listRowBackground(Rectangle().fill(.thinMaterial))

                    Button { labelToEdit = nil; isShowingEditSheet = true } label: { HStack { Image(systemName: "plus.circle.fill").foregroundColor(.accentColor).font(.title2); Text("新しいカテゴリを追加") } }.listRowBackground(Rectangle().fill(.thinMaterial))
                }
            }.scrollContentBackground(.hidden).background(Color.clear)
        }
        .navigationTitle("カテゴリ編集").onAppear { incomeColorHex = appData.incomeColorHex }
        .sheet(isPresented: $isShowingEditSheet) {
            // EditLabelSheet は後続のファイルで定義されるため、ここでは Placeholder
            Text("Placeholder: Edit Label Sheet")
        }
    }
}
