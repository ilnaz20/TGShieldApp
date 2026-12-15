import Foundation

struct TGUser: Codable, Identifiable, Hashable {
    let id: Int64
    let first_name: String
    let last_name: String?
    let username: String?
    let phone: String?
    
    var fullName: String {
        "\(first_name) \(last_name ?? "")".trimmingCharacters(in: .whitespaces)
    }
}

struct TGDialog: Codable, Identifiable, Hashable {
    let id: Int64
    var title: String
    let type: String // "user", "group", "channel", "bot"
    var unread_count: Int
    let pinned: Bool?
    let last_message: String?
    let date: String?
    let username: String?
    let avatar: String?
}

struct TGInlineButton: Codable, Identifiable, Hashable {
    var id: String { text + (url ?? "") + (callback_data ?? "") }
    let text: String
    let url: String?
    let callback_data: String?
}

struct TGPollOption: Codable, Identifiable, Hashable {
    var id: String { text }
    let text: String
    let voter_count: Int
}

struct TGPoll: Codable, Hashable {
    let question: String
    let total_voters: Int
    let is_closed: Bool
    let options: [TGPollOption]
}

struct TGMessage: Codable, Identifiable, Hashable {
    let id: Int
    let sender: String
    let is_outgoing: Bool
    let text: String
    let time: String
    let media_type: String?
    let media_url: String?
    let video_url: String?
    let poll: TGPoll?
    let views: Int?
    let reply_to_id: Int?
    let buttons: [[TGInlineButton]]?
}

struct TGContact: Codable, Identifiable, Hashable {
    let id: Int64
    let name: String
    let phone: String?
    let username: String?
    let status: String?
    let avatar: String?
}

struct TGCallItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let avatar: String?
    let type: CallType
    let date: String
    let duration: String?
    
    enum CallType {
        case incoming
        case outgoing
        case missed
    }
}

struct StatusResponse: Codable {
    let authorized: Bool
    let user: TGUser?
}

struct SendCodeResponse: Codable {
    let ok: Bool
    let token: String?
    let phone_code_hash: String?
    let detail: String?
}

struct SignInResponse: Codable {
    let ok: Bool
    let status: String?
    let user: TGUser?
    let token: String?
    let detail: String?
}

struct DialogsResponse: Codable {
    let ok: Bool
    let dialogs: [TGDialog]?
    let detail: String?
}

struct MessagesResponse: Codable {
    let ok: Bool
    let messages: [TGMessage]?
    let detail: String?
}

struct ContactsResponse: Codable {
    let ok: Bool
    let contacts: [TGContact]?
    let detail: String?
}

struct SendMessageResponse: Codable {
    let ok: Bool
    let detail: String?
}

struct QRStartResponse: Codable {
    let ok: Bool
    let token: String?
    let qr_url: String?
    let expires: Double?
    let detail: String?
}

struct QRCheckResponse: Codable {
    let ok: Bool
    let status: String?
    let user: TGUser?
    let qr_url: String?
    let detail: String?
}

struct EmailSendResponse: Codable {
    let ok: Bool
    let message: String?
    let code_hint: String?
    let detail: String?
}
