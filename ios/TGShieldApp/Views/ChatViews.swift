import SwiftUI
import SafariServices
import AVKit
import PhotosUI

// MARK: - Color Hex Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Native Apple Xcode Visual Effect Blur (Liquid Glass Core)
struct VisualEffectBlur: UIViewRepresentable {
    var blurStyle: UIBlurEffect.Style = .systemUltraThinMaterialDark
    
    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: UIBlurEffect(style: blurStyle))
        return view
    }
    
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        uiView.effect = UIBlurEffect(style: blurStyle)
    }
}

// MARK: - Liquid Glass Modifier (Apple System Material + Specular Sheen)
struct LiquidGlassModifier: ViewModifier {
    var cornerRadius: CGFloat = 16
    var isPill: Bool = false
    
    func body(content: Content) -> some View {
        content
            .background(
                Group {
                    if isPill {
                        Capsule()
                            .fill(.ultraThinMaterial)
                            .background(VisualEffectBlur(blurStyle: .systemUltraThinMaterialDark).clipShape(Capsule()))
                            .overlay(
                                Capsule()
                                    .stroke(
                                        LinearGradient(
                                            colors: [
                                                Color.white.opacity(0.38),
                                                Color.white.opacity(0.10),
                                                Color.white.opacity(0.04),
                                                Color.white.opacity(0.22)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                    } else {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(.ultraThinMaterial)
                            .background(VisualEffectBlur(blurStyle: .systemUltraThinMaterialDark).clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)))
                            .overlay(
                                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                    .stroke(
                                        LinearGradient(
                                            colors: [
                                                Color.white.opacity(0.38),
                                                Color.white.opacity(0.10),
                                                Color.white.opacity(0.04),
                                                Color.white.opacity(0.22)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                    }
                }
            )
            .shadow(color: Color.black.opacity(0.45), radius: 14, x: 0, y: 6)
    }
}

extension View {
    func liquidGlass(cornerRadius: CGFloat = 16, isPill: Bool = false) -> some View {
        modifier(LiquidGlassModifier(cornerRadius: cornerRadius, isPill: isPill))
    }
}

// MARK: - Main Tab Bar View (Liquid Glass Style from "Мои Камеры" & Telegram)
struct MainTabsContainerView: View {
    @EnvironmentObject var service: TGService
    @State private var selectedTab: TabItem = .chats
    @State private var selectedChat: TGDialog? = nil
    @State private var activeCallTarget: (name: String, avatar: String?)? = nil
    
    enum TabItem: String, CaseIterable {
        case contacts = "Контакты"
        case calls = "Звонки"
        case chats = "Чаты"
        case settings = "Настройки"
        
        var icon: String {
            switch self {
            case .contacts: return "person.crop.circle"
            case .calls: return "phone.fill"
            case .chats: return "bubble.left.and.bubble.right.fill"
            case .settings: return "gearshape.fill"
            }
        }
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Ambient Liquid Glass Wallpaper with subtle color depth
            ZStack {
                LinearGradient(
                    colors: [
                        Color(hex: "080B10"),
                        Color(hex: "0F141D"),
                        Color(hex: "090C12")
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                RadialGradient(
                    colors: [Color(hex: "2AABEE").opacity(0.12), Color.clear],
                    center: .topTrailing,
                    startRadius: 40,
                    endRadius: 450
                )
                .ignoresSafeArea()
            }
            
            // Main Content Area
            Group {
                switch selectedTab {
                case .chats:
                    ChatsListView(selectedChat: $selectedChat, onStartCall: { name, avatar in
                        activeCallTarget = (name, avatar)
                    })
                case .contacts:
                    ContactsView(onSelectContact: { contact in
                        selectedChat = TGDialog(
                            id: contact.id,
                            title: contact.name,
                            type: "user",
                            unread_count: 0,
                            pinned: false,
                            last_message: nil,
                            date: "Сейчас",
                            username: contact.username,
                            avatar: contact.avatar
                        )
                    }, onStartCall: { name, avatar in
                        activeCallTarget = (name, avatar)
                    })
                case .calls:
                    CallsView(onStartCall: { name, avatar in
                        activeCallTarget = (name, avatar)
                    })
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // FLOATING LIQUID GLASS TAB BAR
            // CRITICAL FIX: DISAPPEARS COMPLETELY WHEN INSIDE A CHAT!
            if selectedChat == nil {
                HStack(spacing: 0) {
                    ForEach(TabItem.allCases, id: \.self) { tab in
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                selectedTab = tab
                            }
                        }) {
                            VStack(spacing: 3) {
                                ZStack {
                                    if selectedTab == tab {
                                        Capsule()
                                            .fill(Color.white.opacity(0.20))
                                            .frame(width: 58, height: 32)
                                            .overlay(
                                                Capsule()
                                                    .stroke(Color.white.opacity(0.26), lineWidth: 1)
                                            )
                                    }
                                    
                                    Image(systemName: tab.icon)
                                        .font(.system(size: 19, weight: selectedTab == tab ? .semibold : .regular))
                                        .foregroundColor(selectedTab == tab ? Color(hex: "2AABEE") : Color.white.opacity(0.55))
                                }
                                .frame(height: 32)
                                
                                Text(tab.rawValue)
                                    .font(.system(size: 10, weight: selectedTab == tab ? .semibold : .regular))
                                    .foregroundColor(selectedTab == tab ? .white : Color.white.opacity(0.55))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.top, 10)
                .padding(.bottom, 12)
                .background(
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .background(VisualEffectBlur(blurStyle: .systemUltraThinMaterialDark).clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous)))
                        .overlay(
                            RoundedRectangle(cornerRadius: 32, style: .continuous)
                                .stroke(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.35), Color.white.opacity(0.08)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        )
                        .shadow(color: Color.black.opacity(0.6), radius: 20, x: 0, y: 10)
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .move(edge: .bottom).combined(with: .opacity)
                ))
            }
        }
        .fullScreenCover(item: Binding(
            get: { activeCallTarget != nil ? CallIdentifiable(name: activeCallTarget!.name, avatar: activeCallTarget!.avatar) : nil },
            set: { if $0 == nil { activeCallTarget = nil } }
        )) { call in
            TelegramCallView(targetName: call.name, targetAvatar: call.avatar) {
                activeCallTarget = nil
            }
        }
    }
}

struct CallIdentifiable: Identifiable {
    let id = UUID()
    let name: String
    let avatar: String?
}

// MARK: - Animated Telegram Liquid Glass Call Screen
struct TelegramCallView: View {
    let targetName: String
    let targetAvatar: String?
    let onEndCall: () -> Void
    
    @State private var isMuted = false
    @State private var isSpeaker = false
    @State private var isVideo = false
    @State private var callDuration = 0
    @State private var wavePhase: Double = 0
    @State private var rippleScale: CGFloat = 1.0
    
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var timeFormatted: String {
        let m = callDuration / 60
        let s = callDuration % 60
        return String(format: "%02d:%02d", m, s)
    }
    
    var body: some View {
        ZStack {
            Color(hex: "07090D").ignoresSafeArea()
            
            RadialGradient(
                colors: [Color(hex: "2AABEE").opacity(0.22), Color.clear],
                center: .top,
                startRadius: 40,
                endRadius: 420
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top Encryption Emojis
                HStack(spacing: 8) {
                    Text("🔐")
                    Text("🍇")
                    Text("⚡")
                    Text("💎")
                    Text("🚀")
                    Text("• E2EE")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(Color.white.opacity(0.7))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .liquidGlass(isPill: true)
                .padding(.top, 40)
                
                Spacer().frame(height: 30)
                
                Text(targetName)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
                
                Text("Идёт вызов • \(timeFormatted)")
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(Color(hex: "2AABEE"))
                    .padding(.top, 4)
                
                Spacer()
                
                // Pulsating Avatar with Glass Ripple Rings
                ZStack {
                    Circle()
                        .stroke(Color(hex: "2AABEE").opacity(0.25), lineWidth: 2)
                        .frame(width: 170, height: 170)
                        .scaleEffect(rippleScale)
                    
                    Circle()
                        .stroke(Color.white.opacity(0.14), lineWidth: 1.5)
                        .frame(width: 140, height: 140)
                        .scaleEffect(rippleScale * 0.95)
                    
                    ZStack {
                        if let avatarUrl = targetAvatar, let url = URL(string: avatarUrl) {
                            AsyncImage(url: url) { phase in
                                if let img = phase.image {
                                    img.resizable().scaledToFill()
                                } else {
                                    fallbackCallAvatar
                                }
                            }
                        } else {
                            fallbackCallAvatar
                        }
                    }
                    .frame(width: 110, height: 110)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 2.5))
                    .shadow(color: Color(hex: "2AABEE").opacity(0.4), radius: 24, x: 0, y: 8)
                }
                
                Spacer()
                
                // Animated Sound Wave Equalizer
                HStack(spacing: 6) {
                    ForEach(0..<9) { i in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: "2AABEE"), Color(hex: "5AC8FA")],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 4, height: waveBarHeight(for: i))
                            .animation(.easeInOut(duration: 0.25).repeatForever().delay(Double(i) * 0.08), value: wavePhase)
                    }
                }
                .frame(height: 40)
                
                Spacer().frame(height: 40)
                
                // Controls
                HStack(spacing: 24) {
                    Button(action: { isMuted.toggle() }) {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(isMuted ? Color.white : Color.white.opacity(0.14))
                                    .frame(width: 58, height: 58)
                                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                                Image(systemName: isMuted ? "mic.slash.fill" : "mic.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(isMuted ? .black : .white)
                            }
                            Text("Звук").font(.system(size: 11)).foregroundColor(.white.opacity(0.7))
                        }
                    }
                    
                    Button(action: { isVideo.toggle() }) {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(isVideo ? Color(hex: "2AABEE") : Color.white.opacity(0.14))
                                    .frame(width: 58, height: 58)
                                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                                Image(systemName: isVideo ? "video.fill" : "video.slash.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.white)
                            }
                            Text("Камера").font(.system(size: 11)).foregroundColor(.white.opacity(0.7))
                        }
                    }
                    
                    Button(action: { isSpeaker.toggle() }) {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(isSpeaker ? Color.white : Color.white.opacity(0.14))
                                    .frame(width: 58, height: 58)
                                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                                Image(systemName: isSpeaker ? "speaker.wave.3.fill" : "speaker.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(isSpeaker ? .black : .white)
                            }
                            Text("Динамик").font(.system(size: 11)).foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
                
                Spacer().frame(height: 36)
                
                Button(action: onEndCall) {
                    HStack(spacing: 10) {
                        Image(systemName: "phone.down.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                        Text("Завершить звонок")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        Capsule()
                            .fill(LinearGradient(colors: [Color(hex: "FF3B30"), Color(hex: "D70015")], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .shadow(color: Color(hex: "FF3B30").opacity(0.5), radius: 16, x: 0, y: 6)
                    )
                    .padding(.horizontal, 36)
                }
                .padding(.bottom, 48)
            }
        }
        .onReceive(timer) { _ in
            callDuration += 1
            wavePhase = Double.random(in: 0...1)
            withAnimation(.easeInOut(duration: 1.2).repeatForever()) {
                rippleScale = rippleScale == 1.0 ? 1.15 : 1.0
            }
        }
    }
    
    private var fallbackCallAvatar: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(hex: "2AABEE"), Color(hex: "1F8ECE")], startPoint: .topLeading, endPoint: .bottomTrailing))
            Text(String(targetName.prefix(1)).uppercased())
                .font(.system(size: 40, weight: .bold))
                .foregroundColor(.white)
        }
    }
    
    private func waveBarHeight(for index: Int) -> CGFloat {
        let base: CGFloat = 8
        let variance = CGFloat((index * 5) % 24)
        return base + variance * CGFloat(0.4 + 0.6 * sin(wavePhase * 3.14 + Double(index)))
    }
}

// MARK: - Chats List View (Official Telegram iOS + Liquid Glass)
struct ChatsListView: View {
    @EnvironmentObject var service: TGService
    @Binding var selectedChat: TGDialog?
    var onStartCall: (String, String?) -> Void
    
    @State private var searchQuery = ""
    @State private var selectedFolder = "Все"
    @State private var isEditMode = false
    @State private var selectedChatIds = Set<Int64>()
    @State private var isComposePresented = false
    
    let folders = ["Все", "IT top", "Сервер", "Личные", "Каналы", "Группы"]
    
    var filteredDialogs: [TGDialog] {
        var list = service.dialogs
        
        if selectedFolder == "Личные" {
            list = list.filter { $0.type == "user" }
        } else if selectedFolder == "Каналы" {
            list = list.filter { $0.type == "channel" }
        } else if selectedFolder == "Группы" {
            list = list.filter { $0.type == "group" }
        } else if selectedFolder == "IT top" {
            list = list.filter { $0.title.contains("Ai") || $0.title.contains("Rozetked") || $0.title.contains("РПО") }
        } else if selectedFolder == "Сервер" {
            list = list.filter { $0.title.contains("Чат-бот") || $0.title.contains("Ps") }
        }
        
        if !searchQuery.isEmpty {
            list = list.filter { $0.title.localizedCaseInsensitiveContains(searchQuery) || ($0.last_message ?? "").localizedCaseInsensitiveContains(searchQuery) }
        }
        return list
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.clear.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header (Изм. | Чаты | 🟢 ⊕ ✏️)
                    HStack(alignment: .center) {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isEditMode.toggle()
                            }
                        }) {
                            Text(isEditMode ? "Готово" : "Изм.")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(Color(hex: "2AABEE"))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .liquidGlass(isPill: true)
                        }
                        
                        Spacer()
                        
                        Text("Чаты")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        HStack(spacing: 8) {
                            Button(action: {
                                Task { await service.fetchDialogs() }
                            }) {
                                HStack(spacing: 4) {
                                    Circle().fill(Color.green).frame(width: 6, height: 6)
                                    Image(systemName: "plus.circle")
                                        .font(.system(size: 15))
                                        .foregroundColor(Color.white.opacity(0.85))
                                }
                                .padding(8)
                                .liquidGlass(cornerRadius: 20)
                            }
                            
                            Button(action: { isComposePresented = true }) {
                                Image(systemName: "square.and.pencil")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 32, height: 32)
                                    .background(
                                        Circle()
                                            .fill(LinearGradient(colors: [Color(hex: "2AABEE"), Color(hex: "229ED9")], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    )
                                    .shadow(color: Color(hex: "2AABEE").opacity(0.4), radius: 6, x: 0, y: 2)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                    
                    // Folder Pills Horizontal Bar
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(folders, id: \.self) { folder in
                                Button(action: {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        selectedFolder = folder
                                    }
                                }) {
                                    Text(folder)
                                        .font(.system(size: 13, weight: selectedFolder == folder ? .semibold : .medium))
                                        .foregroundColor(selectedFolder == folder ? .white : Color.white.opacity(0.55))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule()
                                                .fill(selectedFolder == folder ? Color.white.opacity(0.22) : Color.white.opacity(0.06))
                                                .overlay(
                                                    Capsule().stroke(
                                                        selectedFolder == folder ? Color.white.opacity(0.3) : Color.white.opacity(0.08),
                                                        lineWidth: 1
                                                    )
                                                )
                                        )
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                    }
                    
                    // Search Bar
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14))
                            .foregroundColor(Color.white.opacity(0.4))
                        
                        TextField("Поиск по сообщениям и чатам", text: $searchQuery)
                            .font(.system(size: 14))
                            .foregroundColor(.white)
                        
                        if !searchQuery.isEmpty {
                            Button(action: { searchQuery = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(Color.white.opacity(0.5))
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.1), lineWidth: 1))
                    )
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    
                    // Dialogs List
                    if service.dialogs.isEmpty && service.isLoading {
                        Spacer()
                        VStack(spacing: 14) {
                            ProgressView().tint(Color(hex: "2AABEE"))
                            Text("Синхронизация Telegram через MTProto...")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.6))
                        }
                        Spacer()
                    } else if filteredDialogs.isEmpty {
                        Spacer()
                        VStack(spacing: 10) {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.system(size: 40))
                                .foregroundColor(Color.white.opacity(0.3))
                            Text("Нет сообщений в этой папке")
                                .font(.system(size: 14))
                                .foregroundColor(Color.white.opacity(0.5))
                        }
                        Spacer()
                    } else {
                        List {
                            ForEach(filteredDialogs) { dialog in
                                HStack(spacing: 10) {
                                    if isEditMode {
                                        Button(action: {
                                            if selectedChatIds.contains(dialog.id) {
                                                selectedChatIds.remove(dialog.id)
                                            } else {
                                                selectedChatIds.insert(dialog.id)
                                            }
                                        }) {
                                            Image(systemName: selectedChatIds.contains(dialog.id) ? "checkmark.circle.fill" : "circle")
                                                .font(.system(size: 20))
                                                .foregroundColor(selectedChatIds.contains(dialog.id) ? Color(hex: "2AABEE") : Color.white.opacity(0.3))
                                        }
                                    }
                                    
                                    Button(action: {
                                        withAnimation(.easeInOut(duration: 0.22)) {
                                            selectedChat = dialog
                                        }
                                    }) {
                                        TelegramChatRow(dialog: dialog)
                                    }
                                }
                                .listRowBackground(Color.clear)
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                .listRowSeparatorTint(Color.white.opacity(0.08))
                            }
                            
                            Color.clear
                                .frame(height: 90)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                        .listStyle(.plain)
                        .refreshable {
                            await service.fetchDialogs()
                        }
                    }
                    
                    // Edit Mode Actions Bar
                    if isEditMode {
                        HStack {
                            Button("Прочитать все") {
                                for id in selectedChatIds {
                                    Task { await service.readHistory(chatId: id) }
                                }
                                isEditMode = false
                                selectedChatIds.removeAll()
                            }
                            .foregroundColor(Color(hex: "2AABEE"))
                            
                            Spacer()
                            
                            Text("Выбрано: \(selectedChatIds.count)")
                                .font(.system(size: 13))
                                .foregroundColor(Color.white.opacity(0.6))
                            
                            Spacer()
                            
                            Button("Удалить") {
                                isEditMode = false
                                selectedChatIds.removeAll()
                            }
                            .foregroundColor(.red)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .liquidGlass(cornerRadius: 16)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 70)
                    }
                }
            }
            .navigationDestination(item: $selectedChat) { chat in
                ChatConversationView(chat: chat, onBack: {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        selectedChat = nil
                    }
                }, onStartCall: onStartCall)
            }
            .sheet(isPresented: $isComposePresented) {
                NewChatModalView { selectedUser in
                    isComposePresented = false
                    selectedChat = TGDialog(
                        id: selectedUser.id,
                        title: selectedUser.name,
                        type: "user",
                        unread_count: 0,
                        pinned: false,
                        last_message: nil,
                        date: "Сейчас",
                        username: selectedUser.username,
                        avatar: selectedUser.avatar
                    )
                }
            }
        }
    }
}

// MARK: - Telegram Chat Row
struct TelegramChatRow: View {
    let dialog: TGDialog
    
    var isSavedMessages: Bool {
        dialog.id == 1603112593 || dialog.title.lowercased() == "ilnaz"
    }
    
    var isTelegramOfficial: Bool {
        dialog.id == 777000 || dialog.title.lowercased() == "telegram"
    }
    
    var isVerified: Bool {
        isTelegramOfficial || dialog.title.contains("Varlamov")
    }
    
    var isMuted: Bool {
        dialog.type == "channel" || isTelegramOfficial || dialog.title.contains("ЧЕЛНЫ")
    }
    
    var displayTitle: String {
        if isSavedMessages { return "Избранное" }
        return dialog.title
    }
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                if isSavedMessages {
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: "2AABEE"), Color(hex: "1F8ECE")], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 52, height: 52)
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                } else if isTelegramOfficial {
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: "2AABEE"), Color(hex: "229ED9")], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 52, height: 52)
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                        .offset(x: -2, y: 1)
                } else if let avatarUrl = dialog.avatar, let url = URL(string: avatarUrl) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 52, height: 52)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
                        case .failure(_), .empty:
                            fallbackAvatar
                        @unknown default:
                            fallbackAvatar
                        }
                    }
                    .frame(width: 52, height: 52)
                } else {
                    fallbackAvatar
                }
            }
            .frame(width: 52, height: 52)
            
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(displayTitle)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    
                    if isVerified {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 13))
                            .foregroundColor(Color(hex: "2AABEE"))
                    }
                    
                    if isMuted {
                        Image(systemName: "speaker.slash.fill")
                            .font(.system(size: 11))
                            .foregroundColor(Color.white.opacity(0.4))
                    }
                    
                    Spacer()
                    
                    Text(dialog.date ?? "")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundColor(Color.white.opacity(0.45))
                    
                    if dialog.pinned == true || isSavedMessages {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 12))
                            .foregroundColor(Color.white.opacity(0.4))
                            .rotationEffect(.degrees(45))
                    }
                }
                
                HStack(alignment: .center, spacing: 6) {
                    Text(dialog.last_message ?? "")
                        .font(.system(size: 14))
                        .foregroundColor(Color.white.opacity(0.6))
                        .lineLimit(2)
                        .lineSpacing(2)
                    
                    Spacer()
                    
                    if dialog.unread_count > 0 {
                        Text("\(dialog.unread_count)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(isMuted ? Color.white.opacity(0.2) : Color(hex: "FE3B30"))
                            )
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private var fallbackAvatar: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: "2AABEE").opacity(0.85),
                            Color(hex: "1F8ECE").opacity(0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 52, height: 52)
                .overlay(Circle().stroke(Color.white.opacity(0.15), lineWidth: 1))
            
            Text(String(dialog.title.prefix(1)).uppercased())
                .font(.system(size: 19, weight: .bold))
                .foregroundColor(.white)
        }
    }
}

// MARK: - Chat Conversation View (Telegram Liquid Glass, Bottom Bleed Safe Area, True Status & Media)
struct ChatConversationView: View {
    let chat: TGDialog
    var onBack: () -> Void
    var onStartCall: (String, String?) -> Void
    
    @EnvironmentObject var service: TGService
    @State private var messageText = ""
    @FocusState private var isFieldFocused: Bool
    
    @State private var previewImageURL: URL? = nil
    @State private var playingVideoURL: URL? = nil
    @State private var showAttachmentOptions: Bool = false
    @State private var showPhotosPicker: Bool = false
    @State private var showFilePicker: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isUploadingMedia: Bool = false
    
    var isReadOnlyChannel: Bool {
        chat.type == "channel"
    }
    
    var body: some View {
        ZStack {
            // Obsidian dark background matching Telegram Dark theme
            Color(hex: "080B10").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Messages List with ScrollViewReader & Bottom Pinning
                ScrollViewReader { proxy in
                    ZStack(alignment: .bottomTrailing) {
                        ScrollView {
                            LazyVStack(spacing: 8) {
                                ForEach(service.activeMessages) { msg in
                                    MessageBubbleView(
                                        msg: msg,
                                        chatType: chat.type,
                                        onOpenImage: { url in previewImageURL = url },
                                        onPlayVideo: { vurl in playingVideoURL = vurl },
                                        onBotButtonClick: { btn in handleBotButton(btn, msgId: msg.id) }
                                    )
                                    .id(msg.id)
                                }
                                
                                // Reliable Bottom Anchor to prevent jumping into darkness
                                Color.clear
                                    .frame(height: 2)
                                    .id("BOTTOM_PIN")
                            }
                            .padding(.horizontal, 12)
                            .padding(.top, 10)
                            .padding(.bottom, 8)
                        }
                        .defaultScrollAnchor(.bottom)
                        .scrollDismissesKeyboard(.interactively)
                        .onTapGesture {
                            isFieldFocused = false
                        }
                        
                        // Floating Scroll-To-Bottom Pill Button
                        Button(action: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                proxy.scrollTo("BOTTOM_PIN", anchor: .bottom)
                            }
                        }) {
                            Image(systemName: "chevron.down")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .liquidGlass(cornerRadius: 18)
                        }
                        .padding(.trailing, 16)
                        .padding(.bottom, 12)
                    }
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            proxy.scrollTo("BOTTOM_PIN", anchor: .bottom)
                        }
                    }
                    .onChange(of: service.activeMessages.count) { _, _ in
                        withAnimation(.easeOut(duration: 0.25)) {
                            proxy.scrollTo("BOTTOM_PIN", anchor: .bottom)
                        }
                    }
                }
                
                // Bottom Message Composer (Authentic Telegram Liquid Glass extending into Safe Area)
                if isReadOnlyChannel {
                    HStack {
                        Spacer()
                        Image(systemName: "megaphone.fill")
                            .font(.system(size: 13))
                            .foregroundColor(Color.white.opacity(0.45))
                        Text("Публикация доступна администраторам")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.55))
                        Spacer()
                    }
                    .padding(.vertical, 16)
                    .background(
                        VisualEffectBlur(blurStyle: .systemUltraThinMaterialDark)
                            .overlay(
                                VStack {
                                    Divider().background(Color.white.opacity(0.12))
                                    Spacer()
                                }
                            )
                            .ignoresSafeArea(edges: .bottom)
                    )
                } else {
                    VStack(spacing: 0) {
                        if isUploadingMedia {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .tint(.white)
                                Text("Отправка файла...")
                                    .font(.system(size: 12))
                                    .foregroundColor(Color.white.opacity(0.7))
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.4))
                        }
                        
                        HStack(spacing: 8) {
                            // Paperclip Button (opens Photo or Document selector)
                            Button(action: {
                                showAttachmentOptions = true
                            }) {
                                Image(systemName: "paperclip")
                                    .font(.system(size: 20))
                                    .foregroundColor(Color.white.opacity(0.8))
                                    .frame(width: 36, height: 36)
                            }
                            
                            // Rounded Capsule Input Box matching Telegram iOS
                            HStack(spacing: 6) {
                                TextField("Сообщение", text: $messageText, axis: .vertical)
                                    .lineLimit(1...5)
                                    .font(.system(size: 15))
                                    .foregroundColor(.white)
                                    .focused($isFieldFocused)
                                    .submitLabel(.send)
                                    .onSubmit {
                                        submitMessage()
                                    }
                                
                                Button(action: {}) {
                                    Image(systemName: "face.smiling")
                                        .font(.system(size: 19))
                                        .foregroundColor(Color.white.opacity(0.4))
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.08))
                                    .overlay(
                                        Capsule()
                                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                                    )
                            )
                            
                            // Send or Mic button
                            if messageText.trimmingCharacters(in: .whitespaces).isEmpty {
                                Button(action: {}) {
                                    Image(systemName: "mic.fill")
                                        .font(.system(size: 19))
                                        .foregroundColor(Color.white.opacity(0.7))
                                        .frame(width: 36, height: 36)
                                }
                            } else {
                                Button(action: submitMessage) {
                                    Image(systemName: "arrow.up.circle.fill")
                                        .font(.system(size: 32))
                                        .foregroundColor(Color(hex: "2AABEE"))
                                        .shadow(color: Color(hex: "2AABEE").opacity(0.5), radius: 6, x: 0, y: 2)
                                }
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.top, 8)
                        .padding(.bottom, 6)
                    }
                    .background(
                        VisualEffectBlur(blurStyle: .systemUltraThinMaterialDark)
                            .overlay(
                                VStack {
                                    Divider().background(Color.white.opacity(0.12))
                                    Spacer()
                                }
                            )
                            .ignoresSafeArea(edges: .bottom)
                    )
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: onBack) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Назад")
                            .font(.system(size: 16))
                    }
                    .foregroundColor(Color(hex: "2AABEE"))
                }
            }
            
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text(chat.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    
                    chatStatusView
                }
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    onStartCall(chat.title, chat.avatar)
                }) {
                    Image(systemName: "phone.fill")
                        .font(.system(size: 15))
                        .foregroundColor(Color(hex: "2AABEE"))
                        .padding(6)
                        .liquidGlass(cornerRadius: 14)
                }
            }
        }
        .onAppear {
            Task {
                await service.readHistory(chatId: chat.id)
                await service.fetchMessages(chatId: chat.id)
            }
        }
        .confirmationDialog("Прикрепить", isPresented: $showAttachmentOptions, titleVisibility: .visible) {
            Button("📷 Фото или видео") {
                showPhotosPicker = true
            }
            Button("📄 Файл или документ") {
                showFilePicker = true
            }
            Button("Отмена", role: .cancel) {}
        }
        .photosPicker(
            isPresented: $showPhotosPicker,
            selection: $selectedPhotoItem,
            matching: .any(of: [.images, .videos])
        )
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.item],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let accessing = url.startAccessingSecurityScopedResource()
                defer {
                    if accessing { url.stopAccessingSecurityScopedResource() }
                }
                if let data = try? Data(contentsOf: url) {
                    let fileName = url.lastPathComponent
                    Task {
                        isUploadingMedia = true
                        _ = await service.sendFile(chatId: chat.id, fileData: data, fileName: fileName)
                        isUploadingMedia = false
                    }
                }
            case .failure(let error):
                print("File selection error: \(error)")
            }
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem = newItem else { return }
            Task {
                isUploadingMedia = true
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    let fileName = "photo_\(Int(Date().timeIntervalSince1970)).jpg"
                    _ = await service.sendFile(chatId: chat.id, fileData: data, fileName: fileName)
                }
                isUploadingMedia = false
                selectedPhotoItem = nil
            }
        }
        .sheet(item: Binding(
            get: { previewImageURL != nil ? ImagePreviewWrapper(url: previewImageURL!) : nil },
            set: { if $0 == nil { previewImageURL = nil } }
        )) { preview in
            ZStack {
                Color.black.ignoresSafeArea()
                AsyncImage(url: preview.url) { phase in
                    if let img = phase.image {
                        img.resizable().scaledToFit()
                    } else {
                        ProgressView().tint(.white)
                    }
                }
            }
        }
        .sheet(item: Binding(
            get: { playingVideoURL != nil ? VideoURLWrapper(url: playingVideoURL!) : nil },
            set: { if $0 == nil { playingVideoURL = nil } }
        )) { wrapper in
            VideoPlayerSheet(url: wrapper.url)
        }
    }
    
    // Genuine presence status matching real Telegram iOS
    @ViewBuilder
    private var chatStatusView: some View {
        if chat.id == service.currentUser?.id {
            Text("сохраненные сообщения")
                .font(.system(size: 11))
                .foregroundColor(Color.white.opacity(0.55))
        } else if chat.type == "channel" {
            Text("канал")
                .font(.system(size: 11))
                .foregroundColor(Color.white.opacity(0.55))
        } else if chat.type == "bot" {
            Text("бот")
                .font(.system(size: 11))
                .foregroundColor(Color.white.opacity(0.55))
        } else if chat.type == "group" {
            Text("группа")
                .font(.system(size: 11))
                .foregroundColor(Color.white.opacity(0.55))
        } else {
            let matchedContact = service.contacts.first(where: { $0.id == chat.id })
            let rawStatus = matchedContact?.status ?? "был(а) недавно"
            if rawStatus.lowercased().contains("онлайн") || rawStatus.lowercased().contains("online") {
                Text("в сети")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color(hex: "2AABEE"))
            } else {
                Text(rawStatus)
                    .font(.system(size: 11))
                    .foregroundColor(Color.white.opacity(0.55))
            }
        }
    }
    
    private func submitMessage() {
        let textToSend = messageText.trimmingCharacters(in: .whitespaces)
        guard !textToSend.isEmpty else { return }
        messageText = ""
        Task {
            _ = await service.sendMessage(chatId: chat.id, text: textToSend)
        }
    }
    
    private func handleBotButton(_ btn: TGInlineButton, msgId: Int) {
        if let urlStr = btn.url, let url = URL(string: urlStr) {
            UIApplication.shared.open(url)
        } else if let cb = btn.callback_data {
            Task {
                await service.sendCallback(chatId: chat.id, messageId: msgId, data: cb)
            }
        }
    }
}

struct VideoURLWrapper: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - Native Video Player Sheet with Autoplay & Audio Session
struct VideoPlayerSheet: View {
    let url: URL
    @Environment(\.dismiss) var dismiss
    @State private var player: AVPlayer? = nil
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            if let player = player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
            } else {
                ProgressView().tint(.white)
            }
            
            VStack {
                HStack {
                    Spacer()
                    Button(action: {
                        player?.pause()
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.white.opacity(0.85))
                            .padding()
                    }
                }
                Spacer()
            }
        }
        .onAppear {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {
                print("Audio session setup error: \(error)")
            }
            let p = AVPlayer(url: url)
            self.player = p
            p.play()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}

struct ImagePreviewWrapper: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - Telegram Poll Card Component (Опрос / Голосование)
struct PollCardView: View {
    let poll: TGPoll
    @State private var selectedOption: String? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "chart.bar.doc.horizontal.fill")
                    .font(.system(size: 16))
                    .foregroundColor(Color(hex: "2AABEE"))
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(poll.question)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                    
                    Text(poll.is_closed ? "Опрос завершён" : "Анонимный опрос")
                        .font(.system(size: 11))
                        .foregroundColor(Color.white.opacity(0.5))
                }
            }
            
            VStack(spacing: 8) {
                ForEach(poll.options) { opt in
                    let percent: Double = poll.total_voters > 0
                        ? Double(opt.voter_count) / Double(poll.total_voters)
                        : 0.0
                    
                    Button(action: {
                        selectedOption = opt.text
                    }) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Image(systemName: selectedOption == opt.text ? "largecircle.fill.circle" : "circle")
                                    .font(.system(size: 15))
                                    .foregroundColor(selectedOption == opt.text ? Color(hex: "2AABEE") : Color.white.opacity(0.5))
                                
                                Text(opt.text)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.white)
                                
                                Spacer()
                                
                                Text("\(Int(percent * 100))%")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(Color.white.opacity(0.75))
                            }
                            
                            // Visual percentage track
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.white.opacity(0.1))
                                        .frame(height: 5)
                                    
                                    Capsule()
                                        .fill(Color(hex: "2AABEE"))
                                        .frame(width: max(4, geo.size.width * CGFloat(percent)), height: 5)
                                }
                            }
                            .frame(height: 5)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            HStack {
                Spacer()
                Text("\(poll.total_voters) ответов")
                    .font(.system(size: 11))
                    .foregroundColor(Color.white.opacity(0.5))
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }
}

// MARK: - Message Bubble View (Photo / Video / Poll / Document / Text / Bot Buttons)
struct MessageBubbleView: View {
    let msg: TGMessage
    let chatType: String
    let onOpenImage: (URL) -> Void
    let onPlayVideo: (URL) -> Void
    let onBotButtonClick: (TGInlineButton) -> Void
    
    var body: some View {
        HStack {
            if msg.is_outgoing { Spacer(minLength: 48) }
            
            VStack(alignment: msg.is_outgoing ? .trailing : .leading, spacing: 6) {
                if !msg.is_outgoing && chatType != "user" {
                    Text(msg.sender)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: "2AABEE"))
                }
                
                // Real Photo Preview
                if msg.media_type == "photo", let mediaUrl = msg.media_url, let url = URL(string: mediaUrl) {
                    Button(action: { onOpenImage(url) }) {
                        AsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(maxWidth: 260, maxHeight: 220)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            default:
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.white.opacity(0.08))
                                    .frame(width: 240, height: 160)
                                    .overlay(
                                        HStack(spacing: 6) {
                                            ProgressView().tint(.white)
                                            Text("Загрузка фото...").font(.system(size: 12)).foregroundColor(.white.opacity(0.6))
                                        }
                                    )
                            }
                        }
                    }
                }
                
                // Real Video Player Thumbnail
                if msg.media_type == "video" {
                    Button(action: {
                        if let vurlStr = msg.video_url ?? msg.media_url, let vurl = URL(string: vurlStr) {
                            onPlayVideo(vurl)
                        }
                    }) {
                        ZStack {
                            if let mediaUrl = msg.media_url, let url = URL(string: mediaUrl) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 250, height: 150)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                    default:
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.white.opacity(0.08))
                                            .frame(width: 250, height: 150)
                                    }
                                }
                            } else {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.white.opacity(0.08))
                                    .frame(width: 250, height: 150)
                            }
                            
                            // Frosted Glass Play Button
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 52, height: 52)
                                .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1.5))
                                .shadow(radius: 6)
                            
                            Image(systemName: "play.fill")
                                .font(.system(size: 22))
                                .foregroundColor(.white)
                                .offset(x: 2)
                        }
                    }
                }
                
                // Interactive Poll / Survey (Полл / Голосование)
                if let poll = msg.poll {
                    PollCardView(poll: poll)
                }
                
                // Document / File preview
                if msg.media_type == "document" {
                    HStack(spacing: 8) {
                        Image(systemName: "doc.fill")
                            .font(.system(size: 20))
                            .foregroundColor(Color(hex: "2AABEE"))
                        Text(msg.media_url ?? "Документ")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                    .padding(8)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                
                // Text Message
                if !msg.text.isEmpty && msg.poll == nil {
                    Text(msg.text)
                        .font(.system(size: 15))
                        .foregroundColor(.white)
                        .lineSpacing(2)
                }
                
                // Time & Status
                HStack(spacing: 4) {
                    Text(msg.time)
                        .font(.system(size: 10))
                        .foregroundColor(Color.white.opacity(0.5))
                    if msg.is_outgoing {
                        Image(systemName: "checkmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Color(hex: "2AABEE"))
                    }
                }
                
                // Bot Inline Buttons
                if let buttonRows = msg.buttons, !buttonRows.isEmpty {
                    VStack(spacing: 5) {
                        ForEach(buttonRows.indices, id: \.self) { rIdx in
                            HStack(spacing: 5) {
                                ForEach(buttonRows[rIdx]) { btn in
                                    Button(action: { onBotButtonClick(btn) }) {
                                        HStack(spacing: 4) {
                                            Text(btn.text)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(.white)
                                            if btn.url != nil {
                                                Image(systemName: "arrow.up.right")
                                                    .font(.system(size: 9))
                                                    .foregroundColor(Color.white.opacity(0.6))
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color.white.opacity(0.12))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.18), lineWidth: 1))
                                    }
                                }
                            }
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        msg.is_outgoing
                            ? Color(hex: "2AABEE").opacity(0.35)
                            : Color.white.opacity(0.08)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(
                                msg.is_outgoing
                                    ? Color(hex: "2AABEE").opacity(0.4)
                                    : Color.white.opacity(0.12),
                                lineWidth: 1
                            )
                    )
            )
            
            if !msg.is_outgoing { Spacer(minLength: 48) }
        }
    }
}

// MARK: - New Chat Modal View (Compose Message)
struct NewChatModalView: View {
    @EnvironmentObject var service: TGService
    @Environment(\.dismiss) var dismiss
    var onSelectContact: (TGContact) -> Void
    @State private var search = ""
    
    var filteredContacts: [TGContact] {
        if search.isEmpty { return service.contacts }
        return service.contacts.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "080B10").ignoresSafeArea()
                
                VStack(spacing: 0) {
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundColor(.gray)
                        TextField("Поиск людей...", text: $search).foregroundColor(.white)
                    }
                    .padding(10)
                    .liquidGlass(cornerRadius: 12)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    
                    VStack(spacing: 0) {
                        composeRow(icon: "person.2.fill", color: Color(hex: "2AABEE"), title: "Создать группу")
                        Divider().background(Color.white.opacity(0.08)).padding(.leading, 50)
                        composeRow(icon: "lock.fill", color: .green, title: "Создать секретный чат")
                        Divider().background(Color.white.opacity(0.08)).padding(.leading, 50)
                        composeRow(icon: "megaphone.fill", color: .orange, title: "Создать канал")
                    }
                    .liquidGlass(cornerRadius: 16)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    
                    List(filteredContacts) { contact in
                        Button(action: { onSelectContact(contact) }) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(Color(hex: "2AABEE").opacity(0.3)).frame(width: 44, height: 44)
                                    Text(String(contact.name.prefix(1))).font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(contact.name).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                                    Text(contact.status ?? "был(а) недавно").font(.system(size: 12)).foregroundColor(.gray)
                                }
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparatorTint(Color.white.opacity(0.08))
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Новое сообщение")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") { dismiss() }.foregroundColor(Color(hex: "2AABEE"))
                }
            }
        }
    }
    
    private func composeRow(icon: String, color: Color, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(.white)
                .frame(width: 32, height: 32)
                .background(color)
                .clipShape(Circle())
            Text(title).font(.system(size: 15)).foregroundColor(.white)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - Contacts Tab View
struct ContactsView: View {
    @EnvironmentObject var service: TGService
    var onSelectContact: (TGContact) -> Void
    var onStartCall: (String, String?) -> Void
    @State private var search = ""
    
    var filteredContacts: [TGContact] {
        if search.isEmpty { return service.contacts }
        return service.contacts.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.clear.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    HStack {
                        Text("Контакты")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        Button(action: {}) {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(Color(hex: "2AABEE"))
                                .padding(8)
                                .liquidGlass(cornerRadius: 16)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundColor(.gray)
                        TextField("Поиск контактов", text: $search).foregroundColor(.white)
                    }
                    .padding(10)
                    .liquidGlass(cornerRadius: 12)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    
                    if filteredContacts.isEmpty {
                        Spacer()
                        VStack(spacing: 10) {
                            ProgressView().tint(Color(hex: "2AABEE"))
                            Text("Загрузка контактов...").foregroundColor(.gray)
                        }
                        Spacer()
                    } else {
                        List(filteredContacts) { contact in
                            Button(action: { onSelectContact(contact) }) {
                                HStack(spacing: 12) {
                                    ZStack {
                                        if let av = contact.avatar, let url = URL(string: av) {
                                            AsyncImage(url: url) { phase in
                                                if let img = phase.image {
                                                    img.resizable().scaledToFill()
                                                } else {
                                                    contactFallback(contact.name)
                                                }
                                            }
                                        } else {
                                            contactFallback(contact.name)
                                        }
                                    }
                                    .frame(width: 46, height: 46)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
                                    
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(contact.name)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(.white)
                                        Text(contact.status ?? "был(а) недавно")
                                            .font(.system(size: 12))
                                            .foregroundColor(contact.status == "онлайн" ? Color(hex: "2AABEE") : Color.white.opacity(0.45))
                                    }
                                    
                                    Spacer()
                                    
                                    Button(action: {
                                        onStartCall(contact.name, contact.avatar)
                                    }) {
                                        Image(systemName: "phone.fill")
                                            .font(.system(size: 14))
                                            .foregroundColor(Color(hex: "2AABEE"))
                                            .padding(8)
                                            .liquidGlass(cornerRadius: 16)
                                    }
                                }
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparatorTint(Color.white.opacity(0.08))
                        }
                        .listStyle(.plain)
                    }
                    
                    Color.clear.frame(height: 70)
                }
            }
            .onAppear {
                Task { await service.fetchContacts() }
            }
        }
    }
    
    private func contactFallback(_ name: String) -> some View {
        ZStack {
            Circle().fill(Color(hex: "2AABEE").opacity(0.35))
            Text(String(name.prefix(1))).font(.system(size: 17, weight: .bold)).foregroundColor(.white)
        }
    }
}

// MARK: - Calls Tab View
struct CallsView: View {
    var onStartCall: (String, String?) -> Void
    @State private var filterSelected = 0
    
    let sampleCalls: [TGCallItem] = [
        TGCallItem(name: "Moon", avatar: "https://ai.iloveputinnnn.ru/tg/avatars/855278341.jpg", type: .incoming, date: "Сегодня, 10:42", duration: "3 мин 12 с"),
        TGCallItem(name: "Дарья", avatar: "https://ai.iloveputinnnn.ru/tg/avatars/868420339.jpg", type: .missed, date: "Вчера, 22:15", duration: nil),
        TGCallItem(name: "Чат-бот Ilnaz", avatar: "https://ai.iloveputinnnn.ru/tg/avatars/8012763920.jpg", type: .outgoing, date: "13 нояб", duration: "1 мин 04 с"),
        TGCallItem(name: "Алина", avatar: "https://ai.iloveputinnnn.ru/tg/avatars/1050259871.jpg", type: .incoming, date: "11 нояб", duration: "5 мин 40 с")
    ]
    
    var visibleCalls: [TGCallItem] {
        if filterSelected == 1 {
            return sampleCalls.filter { $0.type == .missed }
        }
        return sampleCalls
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.clear.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    Picker("Звонки", selection: $filterSelected) {
                        Text("Все").tag(0)
                        Text("Пропущенные").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 8)
                    
                    List(visibleCalls) { call in
                        HStack(spacing: 12) {
                            ZStack {
                                if let av = call.avatar, let url = URL(string: av) {
                                    AsyncImage(url: url) { phase in
                                        if let img = phase.image {
                                            img.resizable().scaledToFill()
                                        } else {
                                            Circle().fill(Color.white.opacity(0.12))
                                        }
                                    }
                                } else {
                                    Circle().fill(Color.white.opacity(0.12))
                                }
                            }
                            .frame(width: 44, height: 44)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
                            
                            VStack(alignment: .leading, spacing: 3) {
                                Text(call.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(call.type == .missed ? .red : .white)
                                
                                HStack(spacing: 4) {
                                    Image(systemName: call.type == .missed ? "phone.arrow.down.left.fill" : "phone.arrow.up.right.fill")
                                        .font(.system(size: 11))
                                        .foregroundColor(call.type == .missed ? .red : Color(hex: "2AABEE"))
                                    Text(call.date)
                                        .font(.system(size: 12))
                                        .foregroundColor(.gray)
                                    if let dur = call.duration {
                                        Text("• \(dur)").font(.system(size: 12)).foregroundColor(.gray)
                                    }
                                }
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                onStartCall(call.name, call.avatar)
                            }) {
                                Image(systemName: "phone.fill")
                                    .font(.system(size: 15))
                                    .foregroundColor(Color(hex: "2AABEE"))
                                    .padding(8)
                                    .liquidGlass(cornerRadius: 16)
                            }
                        }
                        .listRowBackground(Color.clear)
                        .listRowSeparatorTint(Color.white.opacity(0.08))
                    }
                    .listStyle(.plain)
                    
                    Color.clear.frame(height: 70)
                }
            }
            .navigationTitle("Звонки")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Settings Tab View
struct SettingsView: View {
    @EnvironmentObject var service: TGService
    
    @State private var isNotificationsSheet = false
    @State private var isPrivacySheet = false
    @State private var isThemeSheet = false
    @State private var isFoldersSheet = false
    
    @AppStorage("tg_notif_sound") private var notifSound = true
    @AppStorage("tg_notif_vibrate") private var notifVibrate = true
    @AppStorage("tg_notif_preview") private var notifPreview = true
    @AppStorage("tg_accent_color") private var accentColorHex = "2AABEE"
    
    var body: some View {
        ZStack {
            Color.clear.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 18) {
                    Text("Настройки")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.top, 14)
                    
                    // User Profile Card
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [Color(hex: accentColorHex), Color(hex: "1F8ECE")], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 62, height: 62)
                            Text("I")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(.white)
                        }
                        
                        VStack(alignment: .leading, spacing: 3) {
                            Text(service.currentUser?.fullName ?? "ilnaz")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                            Text("+7 (937) 041-99-56")
                                .font(.system(size: 13))
                                .foregroundColor(Color.white.opacity(0.6))
                            Text("@\(service.currentUser?.username ?? "ilnazz2")")
                                .font(.system(size: 13))
                                .foregroundColor(Color(hex: accentColorHex))
                        }
                        Spacer()
                    }
                    .padding(16)
                    .liquidGlass(cornerRadius: 18)
                    
                    // Connection Status
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Circle().fill(Color.green).frame(width: 8, height: 8)
                            Text("Прямой MTProto Shield (Без VPN)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                            Spacer()
                            Text("Активен (0ms)")
                                .font(.system(size: 12))
                                .foregroundColor(.green)
                        }
                        Divider().background(Color.white.opacity(0.1))
                        HStack {
                            Text("Сервер маршрутизации")
                                .font(.system(size: 13))
                                .foregroundColor(Color.white.opacity(0.6))
                            Spacer()
                            Text("ai.iloveputinnnn.ru (NL)")
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(16)
                    .liquidGlass(cornerRadius: 18)
                    
                    // Options
                    VStack(spacing: 0) {
                        Button(action: { isNotificationsSheet = true }) {
                            settingsRow(icon: "bell.fill", color: .red, title: "Уведомления и звуки")
                        }
                        Divider().background(Color.white.opacity(0.08)).padding(.leading, 50)
                        Button(action: { isPrivacySheet = true }) {
                            settingsRow(icon: "lock.fill", color: .gray, title: "Конфиденциальность")
                        }
                        Divider().background(Color.white.opacity(0.08)).padding(.leading, 50)
                        Button(action: { isThemeSheet = true }) {
                            settingsRow(icon: "paintpalette.fill", color: Color(hex: accentColorHex), title: "Оформление (Liquid Glass)")
                        }
                        Divider().background(Color.white.opacity(0.08)).padding(.leading, 50)
                        Button(action: { isFoldersSheet = true }) {
                            settingsRow(icon: "folder.fill", color: .blue, title: "Папки с чатами")
                        }
                    }
                    .liquidGlass(cornerRadius: 18)
                    
                    Color.clear.frame(height: 80)
                }
                .padding(.horizontal, 16)
            }
        }
        .sheet(isPresented: $isNotificationsSheet) {
            NavigationStack {
                ZStack {
                    Color(hex: "080B10").ignoresSafeArea()
                    VStack(spacing: 16) {
                        Toggle("Звуки сообщений", isOn: $notifSound).foregroundColor(.white)
                        Toggle("Вибрация", isOn: $notifVibrate).foregroundColor(.white)
                        Toggle("Предпросмотр текста", isOn: $notifPreview).foregroundColor(.white)
                        Spacer()
                    }
                    .padding(20)
                }
                .navigationTitle("Уведомления")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .sheet(isPresented: $isThemeSheet) {
            NavigationStack {
                ZStack {
                    Color(hex: "080B10").ignoresSafeArea()
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Акцентный цвет интерфейса:")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                        
                        HStack(spacing: 16) {
                            themeColorPill(name: "Синий", hex: "2AABEE")
                            themeColorPill(name: "Изумруд", hex: "34C759")
                            themeColorPill(name: "Фиолет", hex: "AF52DE")
                            themeColorPill(name: "Янтарь", hex: "FF9500")
                        }
                        
                        Text("Apple Visual Effect Material (Liquid Glass) активен для всех диалогов и панелей.")
                            .font(.system(size: 13))
                            .foregroundColor(.gray)
                        Spacer()
                    }
                    .padding(20)
                }
                .navigationTitle("Оформление")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .sheet(isPresented: $isPrivacySheet) {
            NavigationStack {
                ZStack {
                    Color(hex: "080B10").ignoresSafeArea()
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Статус безопасности:").foregroundColor(.white).font(.headline)
                        Text("• Сквозное шифрование MTProto активно").foregroundColor(.green)
                        Text("• Двухэтапная аутентификация включена").foregroundColor(.white.opacity(0.8))
                        Text("• Сессия: Rotterdam Gateway NL").foregroundColor(.white.opacity(0.8))
                        Spacer()
                    }
                    .padding(20)
                }
                .navigationTitle("Конфиденциальность")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .sheet(isPresented: $isFoldersSheet) {
            NavigationStack {
                ZStack {
                    Color(hex: "080B10").ignoresSafeArea()
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Активные вкладки:").foregroundColor(.white).font(.headline)
                        Text("📁 Все чаты").foregroundColor(.white)
                        Text("📁 IT top").foregroundColor(.white)
                        Text("📁 Сервер").foregroundColor(.white)
                        Text("📁 Личные").foregroundColor(.white)
                        Text("📁 Каналы").foregroundColor(.white)
                        Text("📁 Группы").foregroundColor(.white)
                        Spacer()
                    }
                    .padding(20)
                }
                .navigationTitle("Папки с чатами")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
    
    private func themeColorPill(name: String, hex: String) -> some View {
        Button(action: { accentColorHex = hex }) {
            VStack(spacing: 6) {
                Circle()
                    .fill(Color(hex: hex))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Circle().stroke(accentColorHex == hex ? Color.white : Color.clear, lineWidth: 3)
                    )
                Text(name).font(.system(size: 11)).foregroundColor(.white)
            }
        }
    }
    
    private func settingsRow(icon: String, color: Color, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            
            Text(title)
                .font(.system(size: 15))
                .foregroundColor(.white)
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.3))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
