import SwiftUI
import PhotosUI

struct OshiManagementView: View {
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) var dismiss
    @State private var showingAddOshi = false
    @State private var showingEditOshi: OshiProfile? = nil
    @State private var showingDeleteAlert = false
    @State private var oshiToDelete: OshiProfile? = nil
    @State private var showPremiumSheet = false
    @State private var showFeaturePreview = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackgroundView {
                    VStack(spacing: 0) {
                        // 推し一覧
                        ScrollView {
                            VStack(spacing: 16) {
                                ForEach(appData.oshiProfiles) { oshi in
                                    OshiRowView(
                                        oshi: oshi,
                                        isSelected: oshi.id == appData.selectedOshiID,
                                        onSelect: {
                                            appData.selectedOshiID = oshi.id
                                            dismiss()
                                        },
                                        onEdit: {
                                            showingEditOshi = oshi
                                        },
                                        onDelete: {
                                            oshiToDelete = oshi
                                            showingDeleteAlert = true
                                        }
                                    )
                                }
                                
                                // 推しを追加ボタン（プレミアム限定）
                                Button(action: {
                                    if appData.isPremium {
                                        showingAddOshi = true
                                    } else {
                                        showFeaturePreview = true
                                    }
                                }) {
                                    HStack {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 20))
                                        Text("推しを追加")
                                            .font(appData.theme.font(size: 16, weight: .medium))
                                        if !appData.isPremium {
                                            Image(systemName: "lock.fill")
                                                .font(.caption)
                                        }
                                    }
                                    .foregroundColor(appData.isPremium ? appData.theme.primaryColor : .gray)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(appData.isPremium ? appData.theme.primaryColor : .gray, style: StrokeStyle(lineWidth: 2, dash: [5]))
                                    )
                                }
                                .padding(.top, 8)
                            }
                            .padding()
                        }
                    }
                }
            }
            .navigationTitle("推しの管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") {
                        dismiss()
                    }
                    .font(appData.theme.font())
                }
            }
            .sheet(isPresented: $showingAddOshi) {
                OshiEditView().environmentObject(appData)
            }
            .sheet(item: $showingEditOshi) { oshi in
                OshiEditView(oshi: oshi).environmentObject(appData)
            }
            .alert("推しを削除", isPresented: $showingDeleteAlert) {
                Button("削除", role: .destructive) {
                    if let oshi = oshiToDelete {
                        appData.deleteOshi(oshi)
                    }
                }
                Button("キャンセル", role: .cancel) {}
            } message: {
                Text("「\(oshiToDelete?.name ?? "")」を削除しますか？\n過去の記録はそのまま残ります。")
            }
            .sheet(isPresented: $showPremiumSheet) {
                PremiumPurchaseView()
                    .environmentObject(appData)
            }
            .sheet(isPresented: $showFeaturePreview) {
                PremiumFeaturePreviewView(
                    featureTitle: "複数推し活管理",
                    featureDescription: "プレミアムなら推しを何人でも追加して、それぞれの推し活を個別に管理できます。",
                    featureIcon: "person.2.fill",
                    benefits: [
                        (icon: "plus.circle.fill", text: "推しを無制限に追加"),
                        (icon: "paintpalette.fill", text: "推しごとにテーマカラーを設定"),
                        (icon: "chart.bar.fill", text: "推しごとの支出を個別に集計")
                    ]
                )
                .environmentObject(appData)
            }
        }
    }
}

struct OshiRowView: View {
    @EnvironmentObject var appData: AppData
    let oshi: OshiProfile
    let isSelected: Bool
    let onSelect: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // アイコン
            if let iconFileName = oshi.iconImageFileName,
               let iconImage = appData.loadOshiIconImage(fileName: iconFileName) {
                Image(uiImage: iconImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(oshi.themeColor.opacity(0.3))
                    .frame(width: 50, height: 50)
                    .overlay(
                        Text(oshi.name.prefix(1))
                            .font(appData.theme.font(size: 20, weight: .bold))
                            .foregroundColor(oshi.themeColor)
                    )
            }
            
            // 名前と総使用額
            VStack(alignment: .leading, spacing: 4) {
                Text(oshi.name)
                    .font(appData.theme.font(size: 18, weight: .semibold))
                    .foregroundColor(.primary)
                
                Text("総使用額: ¥\(appData.expenses.filter { $0.isOshi && $0.oshiID == oshi.id }.reduce(0) { $0 + $1.amount }.formatted())")
                    .font(appData.theme.font(size: 14))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // 選択状態のインジケーター
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(oshi.themeColor)
            }
            
            // 編集・削除ボタン
            Menu {
                Button(action: onEdit) {
                    Label("編集", systemImage: "pencil")
                }
                Button(role: .destructive, action: onDelete) {
                    Label("削除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18))
                    .foregroundColor(.secondary)
                    .padding(8)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? oshi.themeColor.opacity(0.1) : Color(.systemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(isSelected ? oshi.themeColor : Color.clear, lineWidth: 2)
                )
        )
        .onTapGesture {
            onSelect()
        }
    }
}

struct OshiEditView: View {
    @EnvironmentObject var appData: AppData
    @Environment(\.dismiss) var dismiss
    
    let oshi: OshiProfile?
    
    @State private var name: String = ""
    @State private var themeColorHex: String = "#FF69B4"
    @State private var fontStyle: FontStyle = .system
    @State private var budget: String = ""
    @State private var startDate: Date? = nil
    @State private var hasStartDate: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var selectedImage: UIImage? = nil
    @State private var tempImage: UIImage? = nil
    @State private var showCropView = false
    @State private var selectedBackgroundItem: PhotosPickerItem? = nil
    @State private var selectedBackgroundImage: UIImage? = nil
    @State private var tempBackgroundImage: UIImage? = nil
    @State private var showBackgroundSetup = false
    @State private var pendingBackgroundImage: UIImage? = nil
    @State private var isLoading: Bool = false
    @State private var backgroundImageOffsetY: Double = 0
    @State private var backgroundImageScale: Double = 1.0
    @State private var dragOffsetY: Double = 0
    @State private var showFullScreenPreview: Bool = false
    @State private var isSnappedToCenter: Bool = false
    @State private var showFontFeaturePreview: Bool = false
    
    init(oshi: OshiProfile? = nil) {
        self.oshi = oshi
    }
    
    // アイコン画像を取得（選択中の画像または既存の画像）
    private var currentIconImage: UIImage? {
        if let image = selectedImage {
            return image
        }
        if let iconFileName = oshi?.iconImageFileName {
            return appData.loadOshiIconImage(fileName: iconFileName)
        }
        return nil
    }
    
    // 背景画像を取得（選択中の画像または既存の画像）
    private var currentBackgroundImage: UIImage? {
        if let image = selectedBackgroundImage {
            return image
        }
        if let bgFileName = oshi?.backgroundImageFileName {
            return appData.loadOshiBackgroundImage(fileName: bgFileName)
        }
        return nil
    }
    
    // 中央スナップのしきい値
    private let snapThreshold: Double = 0.05

    // ドラッグ中の合成オフセット（スナップ付き）
    private var effectiveOffsetY: Double {
        let raw = backgroundImageOffsetY + dragOffsetY
        let clamped = min(1, max(-1, raw))
        // 中央付近ならスナップ
        if abs(clamped) < snapThreshold {
            return 0
        }
        return clamped
    }

    // 推しカラーのBinding
    private var themeColorBinding: Binding<Color> {
        Binding(
            get: { Color(hex: themeColorHex) ?? .pink },
            set: { themeColorHex = $0.toHex() ?? "#FF69B4" }
        )
    }
    
    @FocusState private var focusedField: EditField?

    private enum EditField {
        case name, budget
    }

    // テーマカラー（推しカラー）
    private var currentThemeColor: Color {
        Color(hex: themeColorHex) ?? .pink
    }

    // セクションヘッダー
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(appData.theme.font(relativeTo: .caption))
            .foregroundColor(.secondary)
            .padding(.horizontal)
    }

    // 基本情報カード（名前＋カラー）
    private var basicInfoCard: some View {
        VStack(spacing: 0) {
            TextField("推しの名前", text: $name)
                .font(appData.theme.font(relativeTo: .body))
                .padding()
                .foregroundColor(currentThemeColor)
                .focused($focusedField, equals: .name)
                .submitLabel(.done)

            Divider().padding(.leading)

            ColorPicker("推しカラー", selection: themeColorBinding)
                .font(appData.theme.font(relativeTo: .body))
                .padding()

            // 編集時のみフォント選択を表示（プレミアム限定）
            if oshi != nil {
                Divider().padding(.leading)
                if appData.isPremium {
                    Picker("フォント", selection: $fontStyle) {
                        ForEach(FontStyle.allCases, id: \.self) { style in
                            Text(style.displayName).tag(style)
                        }
                    }
                    .font(appData.theme.font(relativeTo: .body))
                    .padding()
                } else {
                    Button {
                        showFontFeaturePreview = true
                    } label: {
                        HStack {
                            Text("フォント")
                                .font(appData.theme.font(relativeTo: .body))
                                .foregroundColor(.primary)
                            Spacer()
                            Text("プレミアム限定")
                                .font(appData.theme.font(relativeTo: .caption))
                                .foregroundColor(.secondary)
                            Image(systemName: "lock.fill")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                        .padding()
                    }
                }
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }

    // アイコンカード
    private var iconCard: some View {
        VStack(spacing: 0) {
            if let image = currentIconImage {
                HStack {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 60, height: 60)
                        .clipShape(Circle())

                    Spacer()

                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Text("写真を変更")
                            .font(appData.theme.font())
                            .foregroundColor(currentThemeColor)
                    }

                    Button(action: {
                        selectedImage = nil
                        tempImage = nil
                        selectedPhotoItem = nil
                    }) {
                        Text("写真を削除")
                            .font(appData.theme.font())
                            .foregroundColor(.red)
                    }
                }
                .padding()
            } else {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    HStack {
                        Text("写真を選択")
                            .foregroundColor(currentThemeColor)
                        Spacer()
                        Image(systemName: "camera")
                            .foregroundColor(currentThemeColor)
                    }
                    .contentShape(Rectangle())
                }
                .padding()
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }

    // 背景画像カード
    private var backgroundImageCard: some View {
        VStack(spacing: 0) {
            if let bgImage = currentBackgroundImage {
                VStack(spacing: 8) {
                    // プレビュー（タップで全画面プレビュー）
                    GeometryReader { geo in
                        let previewW = geo.size.width
                        let previewH: CGFloat = 150

                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(uiColor: .systemGroupedBackground))

                            let imgSize = bgImage.size
                            let fillScale = max(previewW / imgSize.width, previewH / imgSize.height)
                            let finalScale = fillScale * backgroundImageScale
                            let renderedW = imgSize.width * finalScale
                            let renderedH = imgSize.height * finalScale
                            let moveRange = abs(renderedH - previewH)
                            let pixelOffset = effectiveOffsetY * moveRange / 2

                            Image(uiImage: bgImage)
                                .resizable()
                                .frame(width: renderedW, height: renderedH)
                                .offset(y: pixelOffset)
                                .frame(width: previewW, height: previewH)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            // 半透明オーバーレイ
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.black.opacity(0.2))
                        }
                        .onTapGesture {
                            showFullScreenPreview = true
                        }
                    }
                    .frame(height: 150)
                    .padding(.horizontal)
                    .padding(.top)

                    // タップでプレビューへの案内
                    HStack(spacing: 4) {
                        Image(systemName: "hand.tap")
                            .font(.system(size: 11))
                        Text("タップして全画面プレビュー・位置調整")
                            .font(appData.theme.font(size: 12))
                    }
                    .foregroundColor(.secondary)

                    HStack {
                        PhotosPicker(selection: $selectedBackgroundItem, matching: .images) {
                            Text("写真を変更")
                                .font(appData.theme.font())
                                .foregroundColor(currentThemeColor)
                        }

                        Spacer()

                        Button(action: {
                            selectedBackgroundImage = nil
                            tempBackgroundImage = nil
                            selectedBackgroundItem = nil
                            backgroundImageOffsetY = 0
                            backgroundImageScale = 1.0
                        }) {
                            Text("写真を削除")
                                .font(appData.theme.font())
                                .foregroundColor(.red)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom)
                }
            } else {
                PhotosPicker(selection: $selectedBackgroundItem, matching: .images) {
                    HStack {
                        Text("写真を選択")
                            .foregroundColor(currentThemeColor)
                        Spacer()
                        Image(systemName: "photo.on.rectangle")
                            .foregroundColor(currentThemeColor)
                    }
                    .contentShape(Rectangle())
                }
                .padding()
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }

    // 予算カード
    private var budgetCard: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("¥")
                    .font(appData.theme.font(relativeTo: .title2))
                    .foregroundColor(.secondary)
                TextField("月額予算", text: $budget)
                    .keyboardType(.numberPad)
                    .font(appData.theme.font(relativeTo: .body))
                    .foregroundColor(currentThemeColor)
                    .focused($focusedField, equals: .budget)
            }
            .padding()
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }

    // 推し記念日カード
    private var startDateCard: some View {
        VStack(spacing: 0) {
            Toggle("推し始めた日を記録する", isOn: $hasStartDate)
                .font(appData.theme.font(relativeTo: .body))
                .padding()

            if hasStartDate {
                Divider().padding(.leading)
                DatePicker(
                    "推し始めた日",
                    selection: Binding(
                        get: { startDate ?? Date() },
                        set: { startDate = $0 }
                    ),
                    displayedComponents: .date
                )
                .font(appData.theme.font(relativeTo: .body))
                .environment(\.locale, Locale(identifier: "ja_JP"))
                .padding()

                if let start = startDate {
                    let days = max(1, (Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: start), to: Calendar.current.startOfDay(for: Date())).day ?? 0) + 1)
                    Divider().padding(.leading)
                    HStack {
                        Image(systemName: "calendar.badge.clock")
                            .foregroundColor(currentThemeColor)
                        Text("推し歴: \(days)日目")
                            .font(appData.theme.font(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding()
                }
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }

    // 保存ボタン
    private var saveButton: some View {
        Button { saveOshi() } label: {
            Text("保存する")
                .font(appData.theme.font(relativeTo: .headline))
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .background(!name.isEmpty ? currentThemeColor : Color.gray.opacity(0.3))
                .clipShape(Capsule())
                .shadow(
                    color: currentThemeColor.opacity(0.3),
                    radius: 10, x: 0, y: 5
                )
        }
        .disabled(name.isEmpty)
        .padding(.horizontal)
        .padding(.bottom)
    }

    // Scrollコンテンツ
    private var scrollContent: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 基本情報
                sectionHeader("基本情報")
                basicInfoCard

                // 編集時のみ追加セクション
                if oshi != nil {
                    sectionHeader("アイコン")
                    iconCard

                    sectionHeader("背景画像")
                    backgroundImageCard

                    sectionHeader("予算")
                    budgetCard

                    sectionHeader("推し記念日")
                    startDateCard
                }

                Color.clear.frame(height: 120)
            }
            .padding(.top)
        }
        .overlay(alignment: .bottom) {
            saveButton
        }
    }
    
    var body: some View {
        ZStack {
            AppBackgroundView {
                NavigationStack {
                    scrollContent
                        .navigationTitle(oshi == nil ? "推しを追加" : "推しを編集")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("閉じる") {
                                    dismiss()
                                }
                                .foregroundColor(currentThemeColor)
                            }
                            ToolbarItemGroup(placement: .keyboard) {
                                Spacer()
                                Button("完了") { focusedField = nil }
                                    .foregroundColor(currentThemeColor)
                            }
                        }
                        .onAppear {
                            if let oshi = oshi {
                                name = oshi.name
                                themeColorHex = oshi.themeColorHex
                                fontStyle = oshi.fontStyle
                                budget = String(oshi.budget)
                                startDate = oshi.startDate
                                hasStartDate = oshi.startDate != nil

                                if let iconFileName = oshi.iconImageFileName {
                                    selectedImage = appData.loadOshiIconImage(fileName: iconFileName)
                                }
                                if let bgFileName = oshi.backgroundImageFileName {
                                    selectedBackgroundImage = appData.loadOshiBackgroundImage(fileName: bgFileName)
                                }
                                backgroundImageOffsetY = oshi.backgroundImageOffsetY ?? 0
                                backgroundImageScale = oshi.backgroundImageScale ?? 1.0
                            } else {
                                themeColorHex = appData.theme.primaryColorHex
                            }
                        }
                        .onChange(of: selectedPhotoItem) { _, newItem in
                            guard let item = newItem else { return }
                            isLoading = true
                            Task {
                                if let data = try? await item.loadTransferable(type: Data.self),
                                   let image = UIImage(data: data) {
                                    await MainActor.run {
                                        self.selectedPhotoItem = nil
                                        Task {
                                            try? await Task.sleep(nanoseconds: 500_000_000)
                                            self.tempImage = image
                                            self.isLoading = false
                                            self.showCropView = true
                                        }
                                    }
                                } else {
                                    await MainActor.run {
                                        self.selectedPhotoItem = nil
                                        self.isLoading = false
                                    }
                                }
                            }
                        }
                        .onChange(of: selectedBackgroundItem) { _, newItem in
                            guard let item = newItem else { return }
                            isLoading = true
                            Task {
                                if let data = try? await item.loadTransferable(type: Data.self),
                                   let image = UIImage(data: data) {
                                    await MainActor.run {
                                        self.selectedBackgroundItem = nil
                                        Task {
                                            try? await Task.sleep(nanoseconds: 500_000_000)
                                            self.tempBackgroundImage = image
                                            self.isLoading = false
                                            self.showBackgroundSetup = true
                                        }
                                    }
                                } else {
                                    await MainActor.run {
                                        self.selectedBackgroundItem = nil
                                        self.isLoading = false
                                    }
                                }
                            }
                        }
                        .fullScreenCover(isPresented: $showCropView) {
                            if let image = tempImage {
                                ImageCropView(image: image, isSquare: true, onCrop: { croppedImage in
                                    selectedImage = croppedImage
                                    tempImage = nil
                                    showCropView = false
                                }, onCancel: {
                                    tempImage = nil
                                    showCropView = false
                                })
                            }
                        }
                        .fullScreenCover(isPresented: $showBackgroundSetup, onDismiss: {
                            if let pending = pendingBackgroundImage {
                                selectedBackgroundImage = pending
                                pendingBackgroundImage = nil
                            }
                            tempBackgroundImage = nil
                        }) {
                            if let bgImage = tempBackgroundImage {
                                BackgroundPositionPreview(
                                    image: bgImage,
                                    offsetY: $backgroundImageOffsetY,
                                    themeColor: Color(hex: themeColorHex) ?? .pink,
                                    onDone: { finalImage in
                                        pendingBackgroundImage = finalImage
                                        showBackgroundSetup = false
                                    },
                                    onCancel: {
                                        showBackgroundSetup = false
                                    },
                                    scale: $backgroundImageScale
                                )
                            }
                        }
                        .fullScreenCover(isPresented: $showFullScreenPreview) {
                            if let bgImage = currentBackgroundImage {
                                BackgroundPositionPreview(
                                    image: bgImage,
                                    offsetY: $backgroundImageOffsetY,
                                    themeColor: Color(hex: themeColorHex) ?? .pink,
                                    scale: $backgroundImageScale
                                )
                            }
                        }
                        .sheet(isPresented: $showFontFeaturePreview) {
                            PremiumFeaturePreviewView(
                                featureTitle: "フォント選択",
                                featureDescription: "プレミアムならお好みのフォントを選んで、推し活画面をもっと自分らしくカスタマイズできます。",
                                featureIcon: "textformat",
                                benefits: [
                                    (icon: "textformat.abc", text: "複数のフォントから選択"),
                                    (icon: "paintpalette.fill", text: "推しごとに異なるフォント"),
                                    (icon: "sparkles", text: "画面全体の雰囲気をチェンジ")
                                ]
                            )
                            .environmentObject(appData)
                        }
                }
            }

            // Loading Overlay
            if isLoading {
                ZStack {
                    Color.black.opacity(0.4).ignoresSafeArea()
                    ProgressView().tint(.white).scaleEffect(1.5)
                }
            }
        }
        .presentationDetents([.large])
    }
    
    private func saveOshi() {
        if let existingOshi = oshi {
            // 編集時：すべての項目を保存
            let budgetAmount = Int(budget) ?? 0
            
            var iconFileName: String? = nil
            if let image = selectedImage {
                iconFileName = appData.saveOshiIconImage(image, for: existingOshi.id)
            } else if selectedImage == nil && existingOshi.iconImageFileName != nil {
                // 写真が削除された場合
                if let oldFileName = existingOshi.iconImageFileName {
                    appData.deleteOshiIconImage(fileName: oldFileName)
                }
            }
            
            var bgFileName: String? = nil
            if let bgImage = selectedBackgroundImage {
                bgFileName = appData.saveOshiBackgroundImage(bgImage, for: existingOshi.id)
            } else if selectedBackgroundImage == nil && existingOshi.backgroundImageFileName != nil {
                // 背景画像が削除された場合
                if let oldFileName = existingOshi.backgroundImageFileName {
                    appData.deleteOshiBackgroundImage(fileName: oldFileName)
                }
            }
            
            var updated = existingOshi
            updated.name = name
            updated.themeColorHex = themeColorHex
            updated.fontStyle = appData.isPremium ? fontStyle : existingOshi.fontStyle
            updated.budget = budgetAmount
            updated.startDate = hasStartDate ? (startDate ?? Date()) : nil
            updated.iconImageFileName = iconFileName ?? existingOshi.iconImageFileName
            updated.backgroundImageFileName = bgFileName ?? existingOshi.backgroundImageFileName
            updated.backgroundImageOffsetY = selectedBackgroundImage != nil ? backgroundImageOffsetY : nil
            updated.backgroundImageScale = selectedBackgroundImage != nil ? backgroundImageScale : nil
            appData.updateOshi(updated)
        } else {
            // 新規作成時：名前とテーマカラーのみ
            let newOshi = OshiProfile(
                name: name,
                iconImageFileName: nil,
                themeColorHex: themeColorHex,
                fontStyle: .system, // デフォルトフォント
                backgroundImageFileName: nil,
                budget: 0 // デフォルト予算
            )
            appData.addOshi(newOshi)
        }
        
        dismiss()
    }
}

// MARK: - フルスクリーン背景プレビュー（ピンチ拡縮+ドラッグ+タブ切替+写真変更）
struct BackgroundPositionPreview: View {
    @State private var currentImage: UIImage
    @Binding var offsetY: Double
    @Binding var scale: Double
    let themeColor: Color
    var onDone: ((UIImage) -> Void)? = nil
    var onCancel: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var dragOffsetY: Double = 0
    @State private var pinchScale: CGFloat = 1.0
    @State private var isSnappedToCenter: Bool = false
    @State private var previewTab: Int = 0
    @State private var photoPickerItem: PhotosPickerItem? = nil
    @State private var isLoadingPhoto: Bool = false

    private let snapThreshold: Double = 0.05

    init(image: UIImage, offsetY: Binding<Double>, themeColor: Color,
         onDone: ((UIImage) -> Void)? = nil, onCancel: (() -> Void)? = nil,
         scale: Binding<Double> = .constant(1.0)) {
        self._currentImage = State(initialValue: image)
        self._offsetY = offsetY
        self._scale = scale
        self.themeColor = themeColor
        self.onDone = onDone
        self.onCancel = onCancel
    }

    // 操作中の実効スケール（ピンチ中の値を反映）
    private func effectiveScale(minScale: Double) -> Double {
        let raw = scale * Double(pinchScale)
        return max(minScale, min(3.0, raw))
    }

    // 操作中の実効オフセット（スナップ付き）
    private var effectiveOffsetY: Double {
        let raw = offsetY + dragOffsetY
        let clamped = min(1, max(-1, raw))
        if abs(clamped) < snapThreshold { return 0 }
        return clamped
    }

    var body: some View {
        GeometryReader { fullGeo in
            let controlH: CGFloat = 180
            let previewH = fullGeo.size.height - controlH
            let screenW = fullGeo.size.width

            // スケール計算
            let imgSize = currentImage.size
            let fillScale = max(screenW / imgSize.width, previewH / imgSize.height)
            let fitScale = min(screenW / imgSize.width, previewH / imgSize.height)
            let minScale = fitScale / fillScale  // 最小スケール = 画像全体が収まるサイズ

            VStack(spacing: 0) {
                // ===== プレビュー領域 =====
                ZStack {
                    Color(uiColor: .systemGroupedBackground)

                    // 背景画像（スケール + オフセット）
                    imageLayer(screenW: screenW, previewH: previewH,
                               fillScale: fillScale, minScale: minScale)

                    // 半透明オーバーレイ
                    Color.black.opacity(0.2)

                    // 中央スナップガイド
                    if isSnappedToCenter && dragOffsetY != 0 {
                        Rectangle()
                            .fill(Color.white.opacity(0.8))
                            .frame(height: 1)
                    }

                    // モックUI（タブ別）
                    mockOverlay(for: previewTab)
                }
                .frame(height: previewH)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            let curScale = effectiveScale(minScale: minScale)
                            let renderedH = imgSize.height * fillScale * curScale
                            // 拡大時も縮小時も移動可能にする（最低50pxの感度を保証）
                            let moveRange = max(50, abs(renderedH - previewH))
                            dragOffsetY = value.translation.height / (moveRange / 2)
                            let raw = offsetY + dragOffsetY
                            let nearCenter = abs(raw) < snapThreshold
                            if nearCenter && !isSnappedToCenter {
                                isSnappedToCenter = true
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } else if !nearCenter {
                                isSnappedToCenter = false
                            }
                        }
                        .onEnded { _ in
                            offsetY = effectiveOffsetY
                            dragOffsetY = 0
                            isSnappedToCenter = false
                        }
                )
                .simultaneousGesture(
                    MagnificationGesture()
                        .onChanged { value in
                            pinchScale = value
                        }
                        .onEnded { value in
                            let newScale = scale * Double(value)
                            scale = max(minScale, min(3.0, newScale))
                            pinchScale = 1.0
                        }
                )

                // ===== 操作パネル =====
                VStack(spacing: 10) {
                    // タブ切替
                    HStack(spacing: 0) {
                        tabButton(icon: "house.fill", label: "ホーム", tab: 0)
                        tabButton(icon: "calendar", label: "カレンダー", tab: 1)
                        tabButton(icon: "chart.bar.fill", label: "統計", tab: 2)
                        tabButton(icon: "clock.arrow.circlepath", label: "履歴", tab: 3)
                        tabButton(icon: "gearshape", label: "設定", tab: 4)
                    }

                    // 中央 + 最適化ボタン
                    HStack(spacing: 10) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                scale = 1.0
                                offsetY = 0
                                dragOffsetY = 0
                            }
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        } label: {
                            let isCentered = abs(scale - 1.0) < 0.05 && abs(offsetY) < 0.05
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.up.and.down")
                                    .font(.system(size: 13))
                                Text("中央")
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .foregroundColor(isCentered ? themeColor : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(isCentered ? Color.white.opacity(0.9) : Color.white.opacity(0.2))
                            )
                        }

                        Button {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                scale = minScale
                                offsetY = 0
                                dragOffsetY = 0
                            }
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        } label: {
                            let isFit = abs(scale - minScale) < 0.05
                            HStack(spacing: 5) {
                                Image(systemName: "aspectratio")
                                    .font(.system(size: 13))
                                Text("最適化")
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .foregroundColor(isFit ? themeColor : .white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(isFit ? Color.white.opacity(0.9) : Color.white.opacity(0.2))
                            )
                        }
                    }

                    // 完了・写真変更・キャンセル
                    HStack(spacing: 10) {
                        Button {
                            if let onDone = onDone {
                                onDone(currentImage)
                            } else {
                                dismiss()
                            }
                        } label: {
                            Text("完了")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(Capsule().fill(themeColor))
                        }

                        PhotosPicker(selection: $photoPickerItem, matching: .images) {
                            Text("写真を変更")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white.opacity(0.8))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(Capsule().stroke(Color.white.opacity(0.4), lineWidth: 1))
                        }

                        Button {
                            if let onCancel = onCancel {
                                onCancel()
                            } else {
                                dismiss()
                            }
                        } label: {
                            Text("戻る")
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.6))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 11)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 14)
                .frame(height: controlH)
                .background(Color.black.opacity(0.9))
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .statusBarHidden()
        .overlay {
            if isLoadingPhoto {
                ZStack {
                    Color.black.opacity(0.5)
                    ProgressView().tint(.white).scaleEffect(1.5)
                }
                .ignoresSafeArea()
            }
        }
        .onChange(of: photoPickerItem) { _, newItem in
            guard let item = newItem else { return }
            isLoadingPhoto = true
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    await MainActor.run {
                        currentImage = uiImage
                        // 新しい写真なのでスケール・オフセットをリセット
                        scale = 1.0
                        offsetY = 0
                        dragOffsetY = 0
                        pinchScale = 1.0
                    }
                }
                await MainActor.run {
                    photoPickerItem = nil
                    isLoadingPhoto = false
                }
            }
        }
    }

    // MARK: - 画像レイヤー
    private func imageLayer(screenW: CGFloat, previewH: CGFloat,
                            fillScale: CGFloat, minScale: Double) -> some View {
        let curScale = effectiveScale(minScale: minScale)
        let imgSize = currentImage.size
        let finalScale = fillScale * curScale
        let renderedW = imgSize.width * finalScale
        let renderedH = imgSize.height * finalScale
        let moveRange = abs(renderedH - previewH)
        let pixelOffset = effectiveOffsetY * moveRange / 2

        return Image(uiImage: currentImage)
            .resizable()
            .frame(width: renderedW, height: renderedH)
            .offset(y: pixelOffset)
            .frame(width: screenW, height: previewH)
            .clipped()
    }

    // MARK: - タブ別モック
    private func mockOverlay(for tab: Int) -> some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 50)

            HStack {
                Text(tabTitle(tab))
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Spacer()
                if tab == 0 {
                    Text("推し名 ▾")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.4))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)

            tabContent(tab)
            Spacer()
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func tabContent(_ tab: Int) -> some View {
        switch tab {
        case 0: // ホーム: バナー → ステータス → 予算 → アクションボタン2x2
            mockCard(height: 40).padding(.horizontal, 16).padding(.bottom, 6)
            mockCard(height: 100).padding(.horizontal, 16).padding(.bottom, 12)
            mockCard(height: 60).padding(.horizontal, 16).padding(.bottom, 12)
            HStack(spacing: 10) { mockCard(height: 70); mockCard(height: 70) }
                .padding(.horizontal, 16).padding(.bottom, 8)
            HStack(spacing: 10) { mockCard(height: 70); mockCard(height: 70) }
                .padding(.horizontal, 16)
        case 1: // カレンダー: バナー → 月ヘッダー → サマリー → カレンダーグリッド
            mockCard(height: 40).padding(.horizontal, 16).padding(.bottom, 6)
            mockCard(height: 36).padding(.horizontal, 16).padding(.bottom, 6)
            mockCard(height: 44).padding(.horizontal, 16).padding(.bottom, 8)
            mockCard(height: 220).padding(.horizontal, 16)
        case 2: // 統計: タイトル → フィルタ → バナー → 円グラフ → トレンド
            mockCard(height: 36).padding(.horizontal, 16).padding(.bottom, 6)
            mockCard(height: 40).padding(.horizontal, 16).padding(.bottom, 6)
            mockCard(height: 160).padding(.horizontal, 16).padding(.bottom, 12)
            mockCard(height: 120).padding(.horizontal, 16)
        case 3: // 履歴: 検索バー → フィルタチップ → サマリー → リスト
            mockCard(height: 40).padding(.horizontal, 16).padding(.bottom, 6)
            mockCard(height: 30).padding(.horizontal, 16).padding(.bottom, 8)
            mockCard(height: 52).padding(.horizontal, 16).padding(.bottom, 8)
            ForEach(0..<3, id: \.self) { _ in
                mockCard(height: 56).padding(.horizontal, 16).padding(.bottom, 6)
            }
        default: // 設定: プレミアム → 外観 → お金 → その他
            mockCard(height: 60).padding(.horizontal, 16).padding(.bottom, 10)
            mockCard(height: 140).padding(.horizontal, 16).padding(.bottom, 10)
            mockCard(height: 56).padding(.horizontal, 16).padding(.bottom, 10)
            mockCard(height: 100).padding(.horizontal, 16)
        }
    }

    private func tabTitle(_ tab: Int) -> String {
        ["ホーム", "カレンダー", "統計", "履歴", "設定"][min(tab, 4)]
    }

    private func tabButton(icon: String, label: String, tab: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { previewTab = tab }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 16))
                Text(label).font(.system(size: 9))
            }
            .foregroundColor(previewTab == tab ? themeColor : .white.opacity(0.5))
            .frame(maxWidth: .infinity)
        }
    }

    private func mockCard(height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color.white.opacity(0.10))
            .frame(height: height)
    }
}

