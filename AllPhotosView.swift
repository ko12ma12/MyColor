import SwiftUI

struct PhotoViewerItem: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct AllPhotosView: View {
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) var dismiss
    
    enum PhotoTab: String, CaseIterable, Identifiable {
        case library = "ライブラリ"
        case events = "イベント"
        var id: String { rawValue }
    }
    @State private var selectedTab: PhotoTab = .library
    @State private var selectedPhotoItem: PhotoViewerItem? = nil
    
    private let gridLayout = Array(repeating: GridItem(.flexible(), spacing: 2), count: 5)
    
    var body: some View {
        NavigationView {
            AppBackgroundView {
                VStack(spacing: 0) {
                    ScrollView {
                        if selectedTab == .library {
                            libraryView
                        } else {
                            eventsFolderView
                        }
                    }
                    Picker("表示モード", selection: $selectedTab) {
                        ForEach(PhotoTab.allCases) { tab in Text(tab.rawValue).tag(tab) }
                    }
                    .pickerStyle(.segmented).padding().background(.ultraThinMaterial)
                }
            }
            .navigationTitle(selectedTab.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("閉じる") { dismiss() } } }
            .fullScreenCover(item: $selectedPhotoItem) { item in SimpleImageViewer(image: item.image) }
        }
    }
    
    private var libraryView: some View {
        let allPhotos: [UIImage] = appData.expenses.compactMap { $0.imageFileName }.compactMap { appData.loadExpenseImage(fileName: $0) }
        return LazyVGrid(columns: gridLayout, spacing: 2) {
            ForEach(allPhotos, id: \.self) { image in
                Button { selectedPhotoItem = PhotoViewerItem(image: image) } label: {
                    Rectangle().fill(Color.clear).aspectRatio(1.0, contentMode: .fit).overlay(Image(uiImage: image).resizable().scaledToFill()).clipped()
                }
            }
        }.padding(2)
    }
    
    private var eventsFolderView: some View {
        let eventsWithPhotos = appData.events.filter { event in appData.expenses.contains { $0.eventID == event.id && $0.imageFileName != nil } }
        return VStack(spacing: 16) {
            ForEach(eventsWithPhotos) { event in
                NavigationLink(destination: EventPhotosView(event: event)) {
                    HStack(spacing: 16) {
                        folderThumbnail(for: event)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(event.title).font(.headline).foregroundColor(.primary)
                            HStack { Image(systemName: event.icon); Text(dateString(event.date)) }.font(.caption).foregroundColor(.secondary)
                            Text("\(appData.expenses.filter { $0.eventID == event.id && $0.imageFileName != nil }.count)枚の写真").font(.caption).foregroundColor(.secondary)
                        }
                        Spacer(); Image(systemName: "chevron.right").foregroundColor(.secondary)
                    }.padding().background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }.padding()
    }
    
    private func folderThumbnail(for event: OshiEvent) -> some View {
        Group {
            if let first = appData.expenses.first(where: { $0.eventID == event.id && $0.imageFileName != nil }), let f = first.imageFileName, let img = appData.loadExpenseImage(fileName: f) {
                Image(uiImage: img).resizable().scaledToFill().frame(width: 80, height: 80).clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.2)).frame(width: 80, height: 80).overlay(Image(systemName: "photo").foregroundColor(.secondary))
            }
        }
    }
    private func dateString(_ date: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "ja_JP"); f.dateFormat = "yyyy/M/d"; return f.string(from: date) }
}

struct EventPhotosView: View {
    @EnvironmentObject var appData: AppData; let event: OshiEvent
    @State private var selectedPhotoItem: PhotoViewerItem? = nil
    private let gridLayout = Array(repeating: GridItem(.flexible(), spacing: 2), count: 5)
    var body: some View {
        AppBackgroundView {
            ScrollView {
                let photos = appData.expenses.filter { $0.eventID == event.id }.compactMap { $0.imageFileName }.compactMap { appData.loadExpenseImage(fileName: $0) }
                LazyVGrid(columns: gridLayout, spacing: 2) {
                    ForEach(photos, id: \.self) { img in
                        Button { selectedPhotoItem = PhotoViewerItem(image: img) } label: {
                            Rectangle().fill(Color.clear).aspectRatio(1.0, contentMode: .fit).overlay(Image(uiImage: img).resizable().scaledToFill()).clipped()
                        }
                    }
                }.padding(2)
            }
        }
        .navigationTitle(event.title)
        .fullScreenCover(item: $selectedPhotoItem) { item in SimpleImageViewer(image: item.image) }
    }
}

struct SimpleImageViewer: View {
    @Environment(\.dismiss) var dismiss; let image: UIImage
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea().onTapGesture { dismiss() }
            Image(uiImage: image).resizable().scaledToFit().onTapGesture { dismiss() }
            Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title).foregroundColor(.white.opacity(0.8)).padding(16) }
        }.statusBar(hidden: true)
    }
}
