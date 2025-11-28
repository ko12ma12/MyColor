import SwiftUI

struct LabelEditView: View {
    @EnvironmentObject private var appData: AppData
    @State private var isShowingEditSheet = false
    @State private var labelToEdit: LabelTag?
    
    // カラーピッカー用のBinding
    // AppDataのincomeColorHexと直接同期させる
    private var incomeColorBinding: Binding<Color> {
        Binding(
            get: { appData.incomeColor },
            set: { appData.incomeColorHex = $0.toHex() ?? "#34C759"; appData.save() }
        )
    }

    var body: some View {
        AppBackgroundView {
            List {
                Section("収入・貯蓄のカラー") {
                    HStack {
                        Image(systemName: "banknote.fill")
                            .foregroundColor(appData.incomeColor)
                            .frame(width: 30)
                        Text("現在の収入カラー")
                            .font(.headline)
                        Spacer()
                        ColorPicker("", selection: incomeColorBinding)
                            .labelsHidden()
                    }
                    .padding(.vertical, 8)
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))

                Section(header: Text("支出カテゴリ")) {
                    ForEach(appData.labels) { label in
                        HStack(spacing: 16) {
                            Text(label.emoji)
                                .font(.system(size: 24))
                                .frame(width: 40, height: 40)
                                .background(label.color.opacity(0.15))
                                .clipShape(Circle())
                            
                            VStack(alignment: .leading) {
                                Text(label.name).font(.headline)
                                HStack(spacing: 4) {
                                    if label.isOshi {
                                        Text("推し活")
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.pink.opacity(0.1))
                                            .foregroundColor(.pink)
                                            .clipShape(Capsule())
                                    }
                                    Text("\(appData.expenses.filter { $0.labelTagID == label.id }.count)件")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundColor(.secondary)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            labelToEdit = label
                            isShowingEditSheet = true
                        }
                    }
                    .onDelete { idx in
                        withAnimation {
                            appData.deleteLabels(at: idx)
                            HapticManager.shared.medium()
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))

                    Button {
                        labelToEdit = nil
                        isShowingEditSheet = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.accentColor)
                                .font(.title2)
                            Text("新しいカテゴリを追加")
                        }
                    }
                    .listRowBackground(Rectangle().fill(.thinMaterial))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.clear)
        }
        .navigationTitle("カテゴリ編集")
        .sheet(isPresented: $isShowingEditSheet) {
            EditLabelSheet(label: labelToEdit)
                .presentationDetents([.medium])
        }
    }
}

// 内部で使う編集シート
private struct EditLabelSheet: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    @State private var isNew: Bool = true
    @State private var currentLabel: LabelTag
    
    // カラーピッカー用Binding
    private var colorBinding: Binding<Color> {
        Binding(
            get: { Color(hex: currentLabel.colorHex) ?? .gray },
            set: { currentLabel.colorHex = $0.toHex() ?? "#888888" }
        )
    }
    
    init(label: LabelTag?) {
        if let label = label {
            _currentLabel = State(initialValue: label)
            _isNew = State(initialValue: false)
        } else {
            _currentLabel = State(initialValue: LabelTag(name: "", emoji: "✨", colorHex: "#FF007F", isOshi: false))
            _isNew = State(initialValue: true)
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("アイコンと色") {
                    HStack {
                        Spacer()
                        Text(currentLabel.emoji)
                            .font(.system(size: 60))
                            .frame(width: 100, height: 100)
                            .background(colorBinding.wrappedValue.opacity(0.2))
                            .clipShape(Circle())
                            .overlay(
                                ColorPicker("", selection: colorBinding)
                                    .labelsHidden()
                                    .offset(x: 30, y: 30)
                            )
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                    
                    HStack {
                        Text("絵文字")
                        Spacer()
                        TextField("😃", text: $currentLabel.emoji)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                            .onChange(of: currentLabel.emoji) { _, new in
                                currentLabel.emoji = String(new.prefix(1))
                            }
                    }
                }
                
                Section("詳細") {
                    TextField("カテゴリ名 (例: 食費)", text: $currentLabel.name)
                    Toggle("推し活カテゴリとして分類", isOn: $currentLabel.isOshi)
                        .tint(.pink)
                }
            }
            .navigationTitle(isNew ? "新規作成" : "編集")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if currentLabel.name.isEmpty { currentLabel.name = "名称未設定" }
                        if isNew {
                            appData.addLabel(currentLabel)
                        } else {
                            appData.updateLabel(currentLabel)
                        }
                        HapticManager.shared.success()
                        dismiss()
                    }
                }
            }
        }
    }
}

// Color -> Hex変換用の拡張
extension Color {
    func toHex() -> String? {
        let uic = UIColor(self)
        guard let components = uic.cgColor.components, components.count >= 3 else {
            return nil
        }
        let r = Float(components[0])
        let g = Float(components[1])
        let b = Float(components[2])
        var a = Float(1.0)
        if components.count >= 4 {
            a = Float(components[3])
        }
        if a != 1.0 {
            return String(format: "%02lX%02lX%02lX%02lX", lroundf(r * 255), lroundf(g * 255), lroundf(b * 255), lroundf(a * 255))
        } else {
            return String(format: "%02lX%02lX%02lX", lroundf(r * 255), lroundf(g * 255), lroundf(b * 255))
        }
    }
}
