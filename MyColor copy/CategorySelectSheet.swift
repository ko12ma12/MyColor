import SwiftUI

struct CategorySelectSheet: View {
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) var dismiss
    
    @Binding var selectedID: UUID?
    var onSelect: ((LabelTag) -> Void)? = nil
    
    var body: some View {
        NavigationStack {
            List {
                Button {
                    selectedID = nil
                    dismiss()
                } label: {
                    HStack {
                        Image(systemName: "circle.slash")
                            .font(.title2).frame(width: 40, height: 40).foregroundColor(.secondary)
                        Text("未選択").font(.headline).foregroundColor(.primary)
                        Spacer()
                        if selectedID == nil { Image(systemName: "checkmark").foregroundColor(.accentColor) }
                    }.padding(.vertical, 4)
                }
                
                ForEach(appData.labels) { label in
                    Button {
                        selectedID = label.id; onSelect?(label); dismiss()
                    } label: {
                        HStack(spacing: 16) {
                            Text(label.emoji).font(.system(size: 28)).frame(width: 44, height: 44).background(label.color.opacity(0.15)).clipShape(Circle())
                            
                            VStack(alignment: .leading) {
                                Text(label.name).font(.headline).foregroundColor(.primary)
                                if label.isOshi {
                                    Text("推し活").font(.caption2).padding(.horizontal, 6).padding(.vertical, 2).background(Color.pink.opacity(0.1)).foregroundColor(.pink).clipShape(Capsule())
                                }
                            }
                            Spacer()
                            if selectedID == label.id { Image(systemName: "checkmark").foregroundColor(.accentColor) }
                        }.padding(.vertical, 4)
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("カテゴリを選択")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink(destination: LabelEditView()) { Text("編集") }
                }
            }
        }
    }
}
