import SwiftUI

struct OshiEventEditView: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    private let editingEvent: OshiEvent?
    @State private var title: String
    @State private var date: Date
    @State private var selectedIcon: String
    @State private var budgetText: String = ""

    init(event: OshiEvent? = nil, initialDate: Date? = nil) {
        self.editingEvent = event
        _title = State(initialValue: event?.title ?? "")
        _date = State(initialValue: event?.date ?? initialDate ?? Date())
        _selectedIcon = State(initialValue: event?.icon ?? "ticket.fill")
        if let b = event?.budget { _budgetText = State(initialValue: String(b)) }
    }
    
    private let icons = ["ticket.fill", "mic.fill", "gift.fill", "heart.fill", "star.fill", "airplane", "bus.fill", "camera.fill", "tshirt.fill", "crown.fill"]

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        VStack(spacing: 0) {
                            TextField("イベント名 (例: ライブ、遠征)", text: $title)
                                .font(.body)
                                .padding()
                            Divider().padding(.leading)
                            
                            HStack {
                                Text("予算").foregroundColor(.primary)
                                Spacer()
                                TextField("未設定", text: $budgetText)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .foregroundColor(.secondary)
                                Text("円").foregroundColor(.secondary)
                            }
                            .padding()
                            Divider().padding(.leading)
                            
                            DatePicker("開催日", selection: $date, displayedComponents: .date)
                                .environment(\.locale, Locale(identifier: "ja_JP"))
                                .padding()
                        }
                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        
                        VStack(alignment: .leading, spacing: 12) {
                            Text("アイコン").font(.caption).foregroundColor(.secondary).padding(.leading)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(icons, id: \.self) { icon in
                                        Button {
                                            selectedIcon = icon
                                            HapticManager.shared.selection()
                                        } label: {
                                            Image(systemName: icon)
                                                .font(.title2)
                                                .foregroundColor(selectedIcon == icon ? .white : .accentColor)
                                                .frame(width: 50, height: 50)
                                                .background(selectedIcon == icon ? Color.accentColor : Color.accentColor.opacity(0.1))
                                                .clipShape(Circle())
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.top)
                }
                
                VStack {
                    Spacer()
                    Button {
                        save()
                    } label: {
                        Text("保存する")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .background(title.isEmpty ? Color.gray.opacity(0.3) : Color.accentColor)
                            .clipShape(Capsule())
                            .shadow(color: Color.accentColor.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    .disabled(title.isEmpty)
                    .padding(.horizontal)
                    .padding(.bottom)
                }
            }
            .navigationTitle(editingEvent == nil ? "イベント作成" : "イベント編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
    
    private func save() {
        let budget = Int(budgetText.filter { $0.isNumber })
        if var event = editingEvent {
            event.title = title; event.date = date; event.icon = selectedIcon; event.budget = budget
            appData.addOrUpdateEvent(event)
        } else {
            appData.addOrUpdateEvent(OshiEvent(title: title, date: date, icon: selectedIcon, budget: budget))
        }
        HapticManager.shared.success()
        dismiss()
    }
}
