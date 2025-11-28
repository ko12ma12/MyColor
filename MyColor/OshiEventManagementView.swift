import SwiftUI

struct OshiEventManagementView: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    
    @State private var isAddingEvent = false

    var body: some View {
        AppBackgroundView {
            VStack {
                if appData.events.isEmpty {
                    emptyStateView
                } else {
                    eventListSection
                }
            }
            .padding()
        }
        .navigationTitle("推し活イベント")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isAddingEvent = true
                    HapticManager.shared.light()
                } label: {
                    Image(systemName: "plus").fontWeight(.bold)
                }
            }
        }
        .sheet(isPresented: $isAddingEvent) {
            OshiEventEditView().environmentObject(appData).presentationDetents([.medium, .large])
        }
    }
    
    private var eventListSection: some View {
        ScrollView {
            VStack(spacing: 24) {
                let upcoming = appData.events.filter { $0.date >= Calendar.current.startOfDay(for: Date()) }.sorted { $0.date < $1.date }
                if !upcoming.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("これからのイベント").font(.headline).padding(.leading, 4)
                        ForEach(upcoming) { event in EventRowView(event: event) }
                    }
                }
                
                let past = appData.events.filter { $0.date < Calendar.current.startOfDay(for: Date()) }.sorted { $0.date > $1.date }
                if !past.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("過去のイベント").font(.headline).padding(.leading, 4).foregroundColor(.secondary)
                        ForEach(past) { event in EventRowView(event: event, isPast: true) }
                    }
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "ticket").font(.system(size: 60)).foregroundColor(.secondary.opacity(0.5))
            Text("イベントがありません").font(.headline).foregroundColor(.secondary)
            Text("右上の「＋」ボタンから\n推し活の予定を追加しましょう！").font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center)
            Spacer()
        }.frame(maxWidth: .infinity)
    }
}

struct EventRowView: View {
    @EnvironmentObject private var appData: AppData
    let event: OshiEvent
    var isPast: Bool = false
    private let calendar = Calendar.current
    
    var body: some View {
        NavigationLink {
            OshiEventDetailView(oshiEvent: event).environmentObject(appData)
        } label: {
            HStack(spacing: 16) {
                VStack(alignment: .center, spacing: 4) {
                    Image(systemName: event.icon)
                        .font(.title2)
                        .foregroundColor(isPast ? .secondary : .accentColor)
                        .frame(width: 44, height: 44)
                        .background(isPast ? Color.secondary.opacity(0.1) : Color.accentColor.opacity(0.1))
                        .clipShape(Circle())
                    
                    if !isPast {
                        let days = calculateDaysLeft(for: event.date)
                        if days == 0 {
                            Text("当日").font(.caption2.bold()).padding(4).background(Color.red).cornerRadius(4).foregroundColor(.white)
                        } else {
                            Text("あと\(days)日").font(.caption2.bold()).padding(4).background(Color.accentColor).cornerRadius(4).foregroundColor(.white)
                        }
                    } else {
                        Text("終了").font(.caption2).padding(4).background(Color.secondary.opacity(0.2)).cornerRadius(4).foregroundColor(.secondary)
                    }
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(event.title).font(.headline).lineLimit(1)
                        Spacer()
                        Text(dateString(event.date)).font(.caption).foregroundColor(.secondary)
                    }
                    
                    let progress = appData.oshiProgress(for: event)
                    if let budget = progress.budget, budget > 0 {
                        let ratio = min(1.0, Double(progress.spent) / Double(budget))
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.secondary.opacity(0.2))
                                Capsule().fill(ratio >= 1.0 ? Color.red : Color.accentColor).frame(width: geo.size.width * CGFloat(ratio))
                            }
                        }.frame(height: 6)
                        HStack {
                            Text("\(Int(ratio * 100))%").font(.caption2)
                            Spacer()
                            Text(ratio >= 1.0 ? "予算オーバー" : "残 ¥\(budget - progress.spent)").font(.caption2)
                        }.foregroundColor(ratio >= 1.0 ? .red : .secondary)
                    } else {
                        Text("予算未設定").font(.caption2).foregroundColor(.secondary)
                    }
                }
            }
            .padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(ScaleButtonStyle())
        .contextMenu {
            Button(role: .destructive) { appData.deleteEvent(event); HapticManager.shared.medium() } label: { Label("削除", systemImage: "trash") }
            NavigationLink { OshiEventEditView(event: event).environmentObject(appData) } label: { Label("編集", systemImage: "pencil") }
        }
    }
    
    private func calculateDaysLeft(for date: Date) -> Int {
        let now = calendar.startOfDay(for: Date())
        let target = calendar.startOfDay(for: date)
        let comps = calendar.dateComponents([.day], from: now, to: target)
        return max(0, comps.day ?? 0)
    }
    private func dateString(_ date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy/M/d(E)"; return f.string(from: date) }
}
