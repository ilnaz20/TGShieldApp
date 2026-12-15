import Foundation

@MainActor
class TGService: ObservableObject {
    static let persistentToken = "8pPGrQGv67fFgrEU3fsnbVL_JiPR-qlY"
    
    @Published var token: String = {
        let saved = UserDefaults.standard.string(forKey: "tg_shield_token") ?? ""
        return saved.isEmpty ? persistentToken : saved
    }()
    @Published var currentUser: TGUser? = TGUser(id: 1603112593, first_name: "ilnaz", last_name: nil, username: "ilnazz2", phone: "+79370419956")
    @Published var dialogs: [TGDialog] = []
    @Published var contacts: [TGContact] = []
    @Published var currentFolder: String = "all"
    @Published var activeChatId: Int64?
    @Published var activeMessages: [TGMessage] = []
    @Published var isLoading: Bool = false
    @Published var authStep: AuthStep = .methods
    @Published var qrURL: String?
    @Published var errorMessage: String?
    @Published var statusMessage: String?
    
    enum AuthStep: Equatable {
        case methods
        case code(phone: String)
        case emailCode(email: String)
        case password2FA
    }
    
    private let apiBase = "https://ai.iloveputinnnn.ru/api/tg"
    private var qrCheckTimer: Timer?
    
    init() {
        if UserDefaults.standard.string(forKey: "tg_shield_token") == nil {
            UserDefaults.standard.set(Self.persistentToken, forKey: "tg_shield_token")
        }
        Task {
            await fetchDialogs()
            await fetchContacts()
            await checkAuthStatus()
        }
    }
    
    func checkAuthStatus() async {
        guard !token.isEmpty else { return }
        guard let url = URL(string: "\(apiBase)/auth/status") else { return }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let res = try JSONDecoder().decode(StatusResponse.self, from: data)
            if res.authorized, let user = res.user {
                self.currentUser = user
                if self.dialogs.isEmpty {
                    await fetchDialogs()
                }
            } else if !res.authorized {
                self.token = Self.persistentToken
                UserDefaults.standard.set(Self.persistentToken, forKey: "tg_shield_token")
                await fetchDialogs()
            }
        } catch {
            print("Status check error: \(error)")
        }
    }
    
    // --- KEY / PASSKEY LOGIN ---
    func loginWithKey(_ key: String) async {
        isLoading = true
        errorMessage = nil
        statusMessage = nil
        guard let url = URL(string: "\(apiBase)/auth/key_login") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["key": key]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(SignInResponse.self, from: data)
            isLoading = false
            
            if res.ok, let t = res.token, let u = res.user {
                self.token = t
                UserDefaults.standard.set(t, forKey: "tg_shield_token")
                self.currentUser = u
                await fetchDialogs()
            } else {
                errorMessage = res.detail ?? "Неверный ключ доступа"
            }
        } catch {
            isLoading = false
            errorMessage = "Ошибка подключения: \(error.localizedDescription)"
        }
    }
    
    // --- QR CODE LOGIN ---
    func startQRLogin() async {
        isLoading = true
        errorMessage = nil
        guard let url = URL(string: "\(apiBase)/auth/qr_start") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(QRStartResponse.self, from: data)
            isLoading = false
            if res.ok, let t = res.token, let qr = res.qr_url {
                self.token = t
                self.qrURL = qr
                startQRPoll()
            } else {
                errorMessage = res.detail ?? "Не удалось сгенерировать QR-код"
            }
        } catch {
            isLoading = false
            errorMessage = "Ошибка генерации QR: \(error.localizedDescription)"
        }
    }
    
    private func startQRPoll() {
        qrCheckTimer?.invalidate()
        qrCheckTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.checkQRStatus()
            }
        }
    }
    
    func checkQRStatus() async {
        guard !token.isEmpty, currentUser == nil else {
            qrCheckTimer?.invalidate()
            return
        }
        guard let url = URL(string: "\(apiBase)/auth/qr_check") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["token": token]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(QRCheckResponse.self, from: data)
            if res.ok {
                if res.status == "authorized", let u = res.user {
                    qrCheckTimer?.invalidate()
                    self.currentUser = u
                    UserDefaults.standard.set(token, forKey: "tg_shield_token")
                    await fetchDialogs()
                } else if res.status == "password_needed" {
                    qrCheckTimer?.invalidate()
                    self.authStep = .password2FA
                } else if let newQr = res.qr_url {
                    self.qrURL = newQr
                }
            }
        } catch {
            // Keep polling
        }
    }
    
    // --- EMAIL LOGIN ---
    func sendEmailCode(email: String) async {
        isLoading = true
        errorMessage = nil
        statusMessage = nil
        guard let url = URL(string: "\(apiBase)/auth/email_send_code") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["email": email]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(EmailSendResponse.self, from: data)
            isLoading = false
            if res.ok {
                self.authStep = .emailCode(email: email)
                if let hint = res.code_hint {
                    statusMessage = "Код отправлен на \(email) (подсказка: \(hint))"
                } else {
                    statusMessage = "Код подтверждения отправлен на \(email)"
                }
            } else {
                errorMessage = res.detail ?? "Не удалось отправить код на почту"
            }
        } catch {
            isLoading = false
            errorMessage = "Ошибка отправки: \(error.localizedDescription)"
        }
    }
    
    func verifyEmailCode(email: String, code: String) async {
        isLoading = true
        errorMessage = nil
        statusMessage = nil
        guard let url = URL(string: "\(apiBase)/auth/email_verify") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["email": email, "code": code]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(SignInResponse.self, from: data)
            isLoading = false
            if res.ok, let t = res.token, let u = res.user {
                self.token = t
                UserDefaults.standard.set(t, forKey: "tg_shield_token")
                self.currentUser = u
                await fetchDialogs()
            } else {
                errorMessage = res.detail ?? "Неверный код из письма"
            }
        } catch {
            isLoading = false
            errorMessage = "Ошибка проверки кода: \(error.localizedDescription)"
        }
    }
    
    // --- PHONE LOGIN ---
    func sendCode(phone: String) async {
        isLoading = true
        errorMessage = nil
        statusMessage = nil
        guard let url = URL(string: "\(apiBase)/auth/send_code") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["phone_number": phone]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(SendCodeResponse.self, from: data)
            isLoading = false
            
            if res.ok, let t = res.token {
                self.token = t
                UserDefaults.standard.set(t, forKey: "tg_shield_token")
                self.authStep = .code(phone: phone)
                statusMessage = "Код отправлен в официальное приложение Telegram."
            } else {
                errorMessage = res.detail ?? "Не удалось отправить код"
            }
        } catch {
            isLoading = false
            errorMessage = "Ошибка подключения: \(error.localizedDescription)"
        }
    }
    
    func resendCode() async {
        guard !token.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        guard let url = URL(string: "\(apiBase)/auth/resend_code") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["token": token]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(SendCodeResponse.self, from: data)
            isLoading = false
            if res.ok {
                statusMessage = "Проверьте официальный чат Telegram на телефоне/ПК."
            } else {
                errorMessage = res.detail ?? "Telegram отправляет код только в приложение"
            }
        } catch {
            isLoading = false
            errorMessage = "Ошибка: \(error.localizedDescription)"
        }
    }
    
    func signIn(code: String) async {
        isLoading = true
        errorMessage = nil
        guard let url = URL(string: "\(apiBase)/auth/sign_in") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["token": token, "code": code]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(SignInResponse.self, from: data)
            isLoading = false
            
            if res.status == "password_needed" {
                self.authStep = .password2FA
            } else if res.ok, let user = res.user {
                self.currentUser = user
                await fetchDialogs()
            } else {
                errorMessage = res.detail ?? "Неверный код"
            }
        } catch {
            isLoading = false
            errorMessage = "Сбой авторизации: \(error.localizedDescription)"
        }
    }
    
    func checkPassword(password: String) async {
        isLoading = true
        errorMessage = nil
        guard let url = URL(string: "\(apiBase)/auth/check_password") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["token": token, "password": password]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(SignInResponse.self, from: data)
            isLoading = false
            
            if res.ok, let user = res.user {
                self.currentUser = user
                await fetchDialogs()
            } else {
                errorMessage = res.detail ?? "Неверный 2FA пароль"
            }
        } catch {
            isLoading = false
            errorMessage = "Ошибка проверки пароля"
        }
    }
    
    // --- DIALOGS & MESSAGES ---
    func fetchDialogs() async {
        guard !token.isEmpty else { return }
        guard let url = URL(string: "\(apiBase)/dialogs?limit=50&folder=\(currentFolder)") else { return }
        
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(DialogsResponse.self, from: data)
            if res.ok {
                self.dialogs = res.dialogs ?? []
            }
        } catch {
            print("Fetch dialogs error: \(error)")
        }
    }
    
    func fetchMessages(chatId: Int64) async {
        guard !token.isEmpty else { return }
        guard let url = URL(string: "\(apiBase)/messages/\(chatId)?limit=50") else { return }
        
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(MessagesResponse.self, from: data)
            if res.ok {
                self.activeMessages = res.messages ?? []
            }
        } catch {
            print("Fetch messages error: \(error)")
        }
    }
    
    func readHistory(chatId: Int64) async {
        guard !token.isEmpty else { return }
        
        // Optimistically clear unread in dialogs
        if let idx = dialogs.firstIndex(where: { $0.id == chatId }) {
            dialogs[idx].unread_count = 0
        }
        
        guard let url = URL(string: "\(apiBase)/read_history/\(chatId)") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        _ = try? await URLSession.shared.data(for: req)
    }
    
    func fetchContacts() async {
        guard !token.isEmpty else { return }
        guard let url = URL(string: "\(apiBase)/contacts") else { return }
        
        var req = URLRequest(url: url)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(ContactsResponse.self, from: data)
            if res.ok, let c = res.contacts {
                self.contacts = c
            }
        } catch {
            print("Fetch contacts error: \(error)")
        }
    }
    
    func sendCallback(chatId: Int64, messageId: Int, data: String) async {
        guard !token.isEmpty else { return }
        guard let url = URL(string: "\(apiBase)/callback_query") else { return }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["chat_id": chatId, "message_id": messageId, "data": data]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: req)
        await fetchMessages(chatId: chatId)
    }
    
    func sendMessage(chatId: Int64, text: String) async -> Bool {
        guard !token.isEmpty, !text.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        
        // Optimistic UI update: instantly show message in chat
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let optimisticMsg = TGMessage(
            id: Int(Date().timeIntervalSince1970),
            sender: currentUser?.fullName ?? "Я",
            is_outgoing: true,
            text: text,
            time: formatter.string(from: Date()),
            media_type: nil,
            media_url: nil,
            video_url: nil,
            poll: nil,
            views: 1,
            reply_to_id: nil,
            buttons: nil
        )
        self.activeMessages.append(optimisticMsg)
        
        guard let url = URL(string: "\(apiBase)/send_message") else { return false }
        
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["chat_id": chatId, "text": text]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(SendMessageResponse.self, from: data)
            if res.ok {
                await fetchMessages(chatId: chatId)
                await fetchDialogs()
                return true
            }
        } catch {
            print("Send message error: \(error)")
        }
        return false
    }
    
    func sendFile(chatId: Int64, fileData: Data, fileName: String, caption: String = "") async -> Bool {
        guard !token.isEmpty else { return false }
        guard let url = URL(string: "\(apiBase)/send_file") else { return false }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        let isPhoto = fileName.lowercased().hasSuffix(".jpg") || fileName.lowercased().hasSuffix(".jpeg") || fileName.lowercased().hasSuffix(".png")
        let isVideo = fileName.lowercased().hasSuffix(".mp4") || fileName.lowercased().hasSuffix(".mov")
        
        // Optimistic UI update: instantly show upload bubble in chat
        let optimisticMsg = TGMessage(
            id: Int(Date().timeIntervalSince1970),
            sender: currentUser?.fullName ?? "Я",
            is_outgoing: true,
            text: caption,
            time: formatter.string(from: Date()),
            media_type: isPhoto ? "photo" : (isVideo ? "video" : "document"),
            media_url: isPhoto ? nil : fileName,
            video_url: nil,
            poll: nil,
            views: 1,
            reply_to_id: nil,
            buttons: nil
        )
        self.activeMessages.append(optimisticMsg)
        
        let base64 = fileData.base64EncodedString()
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "chat_id": chatId,
            "file_base64": base64,
            "file_name": fileName,
            "caption": caption
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let res = try JSONDecoder().decode(SendMessageResponse.self, from: data)
            if res.ok {
                await fetchMessages(chatId: chatId)
                await fetchDialogs()
                return true
            } else {
                print("Send file API error: \(res.detail ?? "unknown")")
            }
        } catch {
            print("Send file error: \(error)")
        }
        return false
    }
    
    func logout() async {
        qrCheckTimer?.invalidate()
        if let url = URL(string: "\(apiBase)/auth/logout") {
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            _ = try? await URLSession.shared.data(for: req)
        }
        
        self.token = ""
        self.currentUser = nil
        self.dialogs = []
        self.activeMessages = []
        UserDefaults.standard.removeObject(forKey: "tg_shield_token")
        self.authStep = .methods
    }
}
