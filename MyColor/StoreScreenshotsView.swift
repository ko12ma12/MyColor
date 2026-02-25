import SwiftUI

// MARK: - スクリーンショット生成用ビュー
struct StoreScreenshotsView: View {
    let demoData: AppData = {
        let data = AppData()
        data.theme.primaryColorHex = "#FF69B4"
        let event = OshiEvent(title: "全国ドームツアー 東京公演", date: Calendar.current.date(byAdding: .day, value: 5, to: Date())!, icon: "ticket.fill", budget: 50000, memo: "絶対優勝する！")
        data.events = [event]
        data.expenses = [
            Expense(title: "チケット代", amount: 12800, date: Date(), labelTagID: nil, memo: "", eventID: event.id, isOshi: true),
            Expense(title: "グッズ事前通販", amount: 25400, date: Date(), labelTagID: nil, memo: "", eventID: event.id, isOshi: true),
        ]
        return data
    }()
    
    // スクショ1枚のサイズ（iPhone 6.5インチ想定）
    let width: CGFloat = 414
    let height: CGFloat = 896
    
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 20) { // App Storeでは少し隙間が空いて並ぶので、あえて隙間を作る
                
                // 【1枚目：左側】
                ZStack {
                    // 共通背景の「左半分」を表示
                    SharedBackground(totalWidth: width * 2, height: height)
                        .frame(width: width, height: height, alignment: .leading) // 左寄せ
                        .clipped()
                    
                    // コンテンツ（スマホ・文字）
                    LeftPageContent(demoData: demoData)
                }
                .frame(width: width, height: height)
                
                // 【2枚目：右側】
                ZStack {
                    // 共通背景の「右半分」を表示
                    SharedBackground(totalWidth: width * 2, height: height)
                        .frame(width: width, height: height, alignment: .trailing) // 右寄せ
                        .clipped()
                    
                    // コンテンツ
                    RightPageContent(demoData: demoData)
                }
                .frame(width: width, height: height)
                
                // 【3枚目：機能紹介（単体）】
                ScreenshotFrame(bgColor: .blue.opacity(0.2)) {
                    VStack(spacing: 20) {
                        Text("推し色に染める")
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(radius: 5)
                            .padding(.top, 80)
                        
                        ThemeSettingsView()
                            .environmentObject(demoData)
                            .frame(width: 320, height: 680)
                            .cornerRadius(32)
                            .shadow(radius: 10)
                    }
                }
                .frame(width: width, height: height)
            }
            .padding()
        }
    }
}

// MARK: - 共通のパノラマ背景（2枚分）
struct SharedBackground: View {
    let totalWidth: CGFloat
    let height: CGFloat
    
    var body: some View {
        ZStack {
            // ベースのグラデーション
            LinearGradient(
                gradient: Gradient(colors: [Color.pink.opacity(0.4), Color.purple.opacity(0.6)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // === 境界線をまたぐ装飾アイテム ===
            
            // 中央に大きなハート（左右にまたがる）
            Image(systemName: "heart.fill")
                .font(.system(size: 300))
                .foregroundColor(.white.opacity(0.15))
                .position(x: totalWidth / 2, y: height / 2)
                .blur(radius: 10)
            
            // 左から右へ流れるペンライトの光
            Path { path in
                path.move(to: CGPoint(x: 0, y: height * 0.8))
                path.addCurve(
                    to: CGPoint(x: totalWidth, y: height * 0.2),
                    control1: CGPoint(x: totalWidth * 0.3, y: height * 0.4),
                    control2: CGPoint(x: totalWidth * 0.7, y: height * 0.9)
                )
            }
            .stroke(
                LinearGradient(colors: [.clear, .white.opacity(0.5), .clear], startPoint: .leading, endPoint: .trailing),
                style: StrokeStyle(lineWidth: 20, lineCap: .round)
            )
            .blur(radius: 20)
            
            // 散りばめられたキラキラ（絶対座標で配置）
            Image(systemName: "sparkle").font(.title).foregroundColor(.white.opacity(0.6))
                .position(x: totalWidth * 0.45, y: height * 0.3) // 境界付近
            Image(systemName: "music.note").font(.largeTitle).foregroundColor(.white.opacity(0.4))
                .position(x: totalWidth * 0.55, y: height * 0.7) // 境界付近
        }
        .frame(width: totalWidth, height: height)
        .ignoresSafeArea()
    }
}

// MARK: - 1枚目の中身
struct LeftPageContent: View {
    let demoData: AppData
    var body: some View {
        VStack {
            VStack(spacing: 10) {
                Text("推し活専用。")
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                Text("愛(出費)を記録しよう。")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.95))
                    .shadow(radius: 2)
            }
            .padding(.top, 60)
            
            Spacer()
            
            // スマホ（右に傾ける）
            HomeTabView(selectedTab: .constant(0))
                .environmentObject(demoData)
                .frame(width: 320, height: 680)
                .cornerRadius(32)
                .background(Color.black) // ベゼル
                .cornerRadius(35)
                .padding(5)
                .background(Color.black.opacity(0.2)) // 影
                .cornerRadius(40)
                .rotationEffect(.degrees(-8)) // 左に傾ける
                .offset(x: 40, y: 20) // 右（画面外方向）に寄せる
        }
    }
}

// MARK: - 2枚目の中身
struct RightPageContent: View {
    let demoData: AppData
    var body: some View {
        VStack {
            VStack(spacing: 10) {
                Text("スケジュールと")
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                Text("出費をひと目で。")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.95))
                    .shadow(radius: 2)
            }
            .padding(.top, 60)
            
            Spacer()
            
            // スマホ（左に傾ける）
            CalendarTabView()
                .environmentObject(demoData)
                .frame(width: 320, height: 680)
                .cornerRadius(32)
                .background(Color.black)
                .cornerRadius(35)
                .padding(5)
                .background(Color.black.opacity(0.2))
                .cornerRadius(40)
                .rotationEffect(.degrees(5)) // 右に傾ける（対になるように）
                .offset(x: -40, y: 20) // 左（1枚目方向）に寄せる
        }
    }
}

// MARK: - 3枚目以降用の汎用フレーム
struct ScreenshotFrame<Content: View>: View {
    let bgColor: Color
    let content: Content
    init(bgColor: Color, @ViewBuilder content: () -> Content) {
        self.bgColor = bgColor
        self.content = content()
    }
    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()
            content
        }
    }
}

#Preview {
    StoreScreenshotsView()
}
