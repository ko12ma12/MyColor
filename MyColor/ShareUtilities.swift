import SwiftUI

struct ShareCardView: View {
    let monthlyTotal: Int
    let themeColor: Color
    
    private var formattedTotal: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: monthlyTotal)) ?? "\(monthlyTotal)"
    }
    
    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [themeColor, themeColor.opacity(0.7), themeColor.opacity(0.4)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            GeometryReader { geo in
                ForEach(0..<6) { i in
                    Image(systemName: i % 2 == 0 ? "sparkle" : "star.fill")
                        .font(.system(size: CGFloat.random(in: 20...40)))
                        .foregroundColor(.white.opacity(Double.random(in: 0.3...0.6)))
                        .position(
                            x: CGFloat.random(in: 0...geo.size.width),
                            y: CGFloat.random(in: 0...geo.size.height)
                        )
                }
            }
            
            VStack(spacing: 20) {
                HStack(spacing: 8) {
                    Image(systemName: "heart.fill")
                        .font(.title2)
                        .foregroundColor(.pink)
                        .shadow(color: .black.opacity(0.1), radius: 2)
                    Text("MyColor 推し活家計簿")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.1), radius: 2)
                }
                .padding(.top, 50)
                
                Spacer()
                
                VStack(spacing: 12) {
                    Text("今月の推しへの愛（総額）")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white.opacity(0.95))
                        .shadow(color: .black.opacity(0.1), radius: 2)
                    
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("¥")
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text(formattedTotal)
                            .font(.system(size: 70, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 4)
                }
                
                Spacer()
                
                VStack(spacing: 6) {
                    Text("#推しへの愛を可視化")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                    Text("あなたもアプリで管理を始めませんか？")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.85))
                }
                .padding(.bottom, 50)
                .shadow(color: .black.opacity(0.1), radius: 2)
            }
            .padding()
        }
        .frame(width: 600, height: 600)
        .background(themeColor)
    }
}

@MainActor
struct ShareImageGenerator {
    static func generate(appData: AppData) -> Image? {
        let calendar = Calendar.current
        let now = Date()
        guard let monthInterval = calendar.dateInterval(of: .month, for: now) else { return nil }
        
        let monthlyOshiTotal = appData.expenses
            .filter { monthInterval.contains($0.date) && $0.isOshi }
            .reduce(0) { $0 + $1.amount }
        
        let cardView = ShareCardView(
            monthlyTotal: monthlyOshiTotal,
            themeColor: appData.theme.primaryColor
        )
        
        let renderer = ImageRenderer(content: cardView)
        renderer.scale = 3.0
        
        if let uiImage = renderer.uiImage {
            return Image(uiImage: uiImage)
        }
        return nil
    }
}
