import SwiftUI

struct OshiEventManagementView: View {
    @EnvironmentObject private var appData: AppData
    @Environment(\.dismiss) private var dismiss
    
    @State private var isAddingEvent = false
    private let calendar = Calendar.current

    private var upcomingEvents: [OshiEvent] {
        let now = calendar.startOfDay(for: Date())
        return appData.events.filter { $0.date >= now }.sorted { $0.date < $1.date }
    }

    private var pastEvents: [OshiEvent] {
        let now = calendar.startOfDay(for: Date())
        return appData.events.filter { $0.date < now }.sorted { $0.date > $1.date }
    }

    var body: some View {
        AppBackgroundView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    if upcomingEvents.isEmpty && pastEvents.isEmpty {
                        emptyStateView
                    } else {
                        if !upcomingEvents.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("これからのイベント").font(.headline).foregroundColor(.secondary).padding(.leading, 4)
                                ForEach(upcomingEvents) { event in
                                    EventRowView(event: event)
                                }
                            }
                        }
                        
                        if !pastEvents.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("過去のイベント").font(.headline).foregroundColor(.secondary).padding(.leading, 4)
                                ForEach(pastEvents) { event in
                                    EventRowView(event: event, isPast: true)
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("推し活イベント")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { isAddingEvent = true; HapticManager.shared.light() } label: { Image(systemName: "plus").fontWeight(.bold) }
                }
            }
            .sheet(isPresented: $isAddingEvent) {
                OshiEventEditView().environmentObject(appData)
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "ticket").font(.system(size: 60)).foregroundColor(.secondary)
            Text("イベントがありません").font(.headline).foregroundColor(.primary)
            Text("右上の「＋」ボタンから\n推し活の予定を追加しましょう！").font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, 40)
    }
}

struct EventRowView: View {
    @EnvironmentObject var appData: AppData
    let event: OshiEvent
    var isPast: Bool = false
    private let calendar = Calendar.current
    
    var body: some View {
        let progress = appData.oshiProgress(for: event)
        let remaining = (progress.budget ?? 0) - progress.spent
        
        NavigationLink {
            OshiEventDetailView(oshiEvent: event)
        } label: {
            HStack(spacing: 16) {
                // アイコンと日付
                VStack(alignment: .center, spacing: 4) {
                    Image(systemName: event.icon).font(.title2).foregroundColor(isPast ? .secondary : .accentColor).frame(width: 44, height: 44).background(isPast ? Color.secondary.opacity(0.1) : Color.accentColor.opacity(0.1)).clipShape(Circle())
                    
                    if !isPast {
                        let daysLeft = calculateDaysLeft(for: event.date)
                        Text(daysLeft <= 0 ? "当日" : "あと\(daysLeft)日").font(.caption2.bold()).padding(.horizontal, 4).background(daysLeft <= 0 ? Color.red : Color.accentColor).cornerRadius(4).foregroundColor(.white)
                    } else {
                        Text("終了").font(.caption2).padding(.horizontal, 4).background(Color.secondary.opacity(0.2)).cornerRadius(4).foregroundColor(.secondary)
                    }
                }
                
                // タイトルと予算進捗
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(event.title.isEmpty ? "イベント" : event.title).font(.headline).foregroundColor(.primary)
                        Spacer()
                        Text(dateString(event.date)).font(.caption2).foregroundColor(.secondary)
                    }
                    
                    if let budget = progress.budget, budget > 0 {
                        let ratio = min(1.0, Double(progress.spent) / Double(budget))
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.secondary.opacity(0.2))
                                Capsule().fill(remaining >= 0 ? Color.accentColor : Color.red).frame(width: geo.size.width * CGFloat(ratio))
                            }
                        }.frame(height: 6)
                        HStack {
                            Text("使用: ¥\(progress.spent)").font(.caption2)
                            Spacer()
                            Text(remaining >= 0 ? "残: ¥\(remaining)" : "オーバー").font(.caption2).foregroundColor(remaining >= 0 ? .secondary : .red)
                        }
                    } else {
                        Text("目標予算未設定").font(.caption2).foregroundColor(.secondary)
                    }
                }
            }
            .padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing) { Button(role: .destructive) { appData.deleteEvent(event) } label: { Label("削除", systemImage: "trash") } }
    }
    
    private func calculateDaysLeft(for date: Date) -> Int {
        let now = calendar.startOfDay(for: Date()); let target = calendar.startOfDay(for: date)
        let comps = calendar.dateComponents([.day], from: now, to: target)
        return max(0, comps.day ?? 0)
    }
    private func dateString(_ date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy/MM/dd(E)"; return f.string(from: date) }
}
