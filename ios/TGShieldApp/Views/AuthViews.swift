import SwiftUI

struct AuthFlowView: View {
    @EnvironmentObject var service: TGService
    
    @State private var selectedTab: AuthTab = .key
    @State private var accessKey = "ilnaz_master"
    @State private var email = "ilnazhamaianov@gmail.com"
    @State private var emailCode = ""
    @State private var phoneNumber = "+79370419956"
    @State private var confirmationCode = ""
    @State private var password2FA = ""
    
    enum AuthTab: String, CaseIterable {
        case key = "🔑 Ключ доступа"
        case email = "✉️ Почта"
        case phone = "📱 Номер"
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                // Camera Style Mode Selector (No neon, pure liquid glass)
                HStack(spacing: 6) {
                    ForEach(AuthTab.allCases, id: \.self) { tab in
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = tab
                            }
                        }) {
                            Text(tab.rawValue)
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(selectedTab == tab ? .white : Color.white.opacity(0.5))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(selectedTab == tab ? Color.white.opacity(0.18) : Color.white.opacity(0.04))
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(selectedTab == tab ? Color.white.opacity(0.3) : Color.white.opacity(0.06), lineWidth: 1)
                                )
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                
                // Main Auth Glass Card
                VStack(alignment: .leading, spacing: 18) {
                    // Header label
                    HStack {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 6, height: 6)
                            Text("MTPROTO DIRECT GATEWAY")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(Color.white.opacity(0.75))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.06))
                        .cornerRadius(6)
                        
                        Spacer()
                        
                        Text("VPN OFF")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(6)
                    }
                    
                    switch service.authStep {
                    case .methods:
                        if selectedTab == .key {
                            keyAuthSection
                        } else if selectedTab == .email {
                            emailAuthSection
                        } else {
                            phoneAuthSection
                        }
                        
                    case .emailCode(let userEmail):
                        emailVerifySection(userEmail: userEmail)
                        
                    case .code(let phone):
                        phoneVerifySection(phone: phone)
                        
                    case .password2FA:
                        twoFactorSection
                    }
                    
                    // Status & Error Messages
                    if let stat = service.statusMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.white)
                            Text(stat)
                                .font(.system(size: 12))
                                .foregroundColor(.white)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.08))
                        .cornerRadius(8)
                    }
                    
                    if let err = service.errorMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(Color.red.opacity(0.9))
                            Text(err)
                                .font(.system(size: 12))
                                .foregroundColor(Color.red.opacity(0.9))
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red.opacity(0.12))
                        .cornerRadius(8)
                    }
                }
                .padding(20)
                .background(Color.white.opacity(0.05))
                .cornerRadius(18)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
                .padding(.horizontal, 16)
                
                Spacer(minLength: 40)
            }
        }
    }
    
    // MARK: - Sections
    
    private var keyAuthSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Вход по Ключу доступа")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("Мгновенная авторизация через Мастер-Ключ или QR-код без ожидания SMS.")
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.6))
            }
            
            // Fast 1-Tap Login Button (Camera Shutter style)
            Button(action: {
                Task {
                    await service.loginWithKey(accessKey)
                }
            }) {
                HStack(spacing: 10) {
                    if service.isLoading {
                        ProgressView().tint(.black)
                    } else {
                        Image(systemName: "key.fill")
                            .font(.system(size: 14))
                        Text("Войти по Мастер-Ключу")
                            .font(.system(size: 14, weight: .bold))
                    }
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white)
                .cornerRadius(12)
            }
            .disabled(service.isLoading)
            
            // Custom Key Field
            VStack(alignment: .leading, spacing: 6) {
                Text("ИЛИ ВВЕДИТЕ СВОЙ КЛЮЧ ДОСТУПА:")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.5))
                
                TextField("Ключ доступа / Session String...", text: $accessKey)
                    .font(.system(size: 14, design: .monospaced))
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                    .foregroundColor(.white)
            }
            
            Divider().background(Color.white.opacity(0.1))
            
            // QR Code Option
            VStack(alignment: .leading, spacing: 8) {
                Text("БЫСТРЫЙ ВХОД ПО QR-КОДУ:")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.5))
                
                if let qr = service.qrURL {
                    VStack(spacing: 10) {
                        Text("QR-токен сгенерирован:")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                        
                        Button(action: {
                            if let url = URL(string: qr) {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            HStack {
                                Image(systemName: "qrcode.viewfinder")
                                Text("Подтвердить в Telegram")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.12))
                            .cornerRadius(10)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(Color.white.opacity(0.04))
                    .cornerRadius(10)
                } else {
                    Button(action: {
                        Task {
                            await service.startQRLogin()
                        }
                    }) {
                        HStack {
                            Image(systemName: "qrcode")
                            Text("Сгенерировать QR для входа")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.08))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.white.opacity(0.15), lineWidth: 1)
                        )
                    }
                }
            }
        }
    }
    
    private var emailAuthSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Вход по Почте")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("Получите 6-значный код подтверждения на ваш Email.")
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.6))
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("EMAIL АДРЕС")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.5))
                
                TextField("example@mail.com", text: $email)
                    .font(.system(size: 15, design: .monospaced))
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                    .foregroundColor(.white)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
            }
            
            Button(action: {
                Task {
                    await service.sendEmailCode(email: email)
                }
            }) {
                HStack(spacing: 8) {
                    if service.isLoading {
                        ProgressView().tint(.black)
                    } else {
                        Text("Отправить код на почту")
                            .font(.system(size: 14, weight: .bold))
                        Image(systemName: "arrow.right")
                    }
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white)
                .cornerRadius(12)
            }
            .disabled(service.isLoading)
        }
    }
    
    private func emailVerifySection(userEmail: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Код из письма")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("Введите 6 цифр, отправленных на \(userEmail)")
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.6))
            }
            
            TextField("123456", text: $emailCode)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .padding(14)
                .background(Color.white.opacity(0.06))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.25), lineWidth: 1)
                )
                .foregroundColor(.white)
                .keyboardType(.numberPad)
            
            Button(action: {
                Task {
                    await service.verifyEmailCode(email: userEmail, code: emailCode)
                }
            }) {
                HStack {
                    if service.isLoading {
                        ProgressView().tint(.black)
                    } else {
                        Text("Подтвердить вход")
                            .font(.system(size: 14, weight: .bold))
                        Image(systemName: "checkmark")
                    }
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white)
                .cornerRadius(12)
            }
            .disabled(service.isLoading)
            
            Button("Изменить Email") {
                service.authStep = .methods
            }
            .font(.system(size: 12))
            .foregroundColor(.gray)
            .frame(maxWidth: .infinity)
        }
    }
    
    private var phoneAuthSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Вход по номеру")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("Прямое подключение к MTProto шлюзу без VPN.")
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.6))
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("НОМЕР ТЕЛЕФОНА")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.5))
                
                TextField("+7 ...", text: $phoneNumber)
                    .font(.system(size: 16, design: .monospaced))
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                    .foregroundColor(.white)
                    .keyboardType(.phonePad)
            }
            
            Button(action: {
                Task {
                    await service.sendCode(phone: phoneNumber)
                }
            }) {
                HStack(spacing: 8) {
                    if service.isLoading {
                        ProgressView().tint(.black)
                    } else {
                        Text("Получить код в Telegram")
                            .font(.system(size: 14, weight: .bold))
                        Image(systemName: "arrow.right")
                    }
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white)
                .cornerRadius(12)
            }
            .disabled(service.isLoading)
        }
    }
    
    private func phoneVerifySection(phone: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Код подтверждения")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("Telegram присылает код в официальный чат «Telegram» на телефоне или ПК.")
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.7))
            }
            
            TextField("12345", text: $confirmationCode)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .padding(14)
                .background(Color.white.opacity(0.06))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.25), lineWidth: 1)
                )
                .foregroundColor(.white)
                .keyboardType(.numberPad)
            
            Button(action: {
                Task {
                    await service.signIn(code: confirmationCode)
                }
            }) {
                HStack {
                    if service.isLoading {
                        ProgressView().tint(.black)
                    } else {
                        Text("Войти")
                            .font(.system(size: 14, weight: .bold))
                        Image(systemName: "checkmark")
                    }
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.white)
                .cornerRadius(12)
            }
            .disabled(service.isLoading)
            
            HStack {
                Button("Запросить повторно") {
                    Task {
                        await service.resendCode()
                    }
                }
                .font(.system(size: 12))
                .foregroundColor(.white)
                
                Spacer()
                
                Button("Изменить номер") {
                    service.authStep = .methods
                }
                .font(.system(size: 12))
                .foregroundColor(.gray)
            }
        }
    }
    
    private var twoFactorSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Облачный пароль (2FA)")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("Введите двухфакторный пароль Telegram.")
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.6))
            }
            
            SecureField("••••••••", text: $password2FA)
                .font(.system(size: 16))
                .padding(12)
                .background(Color.white.opacity(0.06))
                .cornerRadius(10)
                .foregroundColor(.white)
            
            Button(action: {
                Task {
                    await service.checkPassword(password: password2FA)
                }
            }) {
                Text("Подтвердить")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .cornerRadius(12)
            }
            .disabled(service.isLoading)
        }
    }
}
