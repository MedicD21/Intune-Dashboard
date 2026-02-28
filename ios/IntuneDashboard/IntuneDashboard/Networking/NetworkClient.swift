import Foundation

enum NetworkError: LocalizedError {
    case invalidURL
    case unauthorized
    case serverError(Int, String)
    case decodingError(Error)
    case noBaseURL

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .unauthorized: return "Session expired. Please sign in again."
        case .serverError(let code, let msg): return "Server error \(code): \(msg)"
        case .decodingError(let e): return "Failed to parse response: \(e.localizedDescription)"
        case .noBaseURL: return "Backend URL not configured. Set it in Settings."
        }
    }
}

@MainActor
final class NetworkClient {
    static let shared = NetworkClient()

    private var baseURL: String {
        UserDefaults.standard.string(forKey: "backendURL") ?? "http://localhost:8000"
    }

    private var sessionToken: String? {
        KeychainHelper.shared.read(key: "sessionToken")
    }

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    // MARK: - Generic request

    private func request<T: Decodable>(
        path: String,
        method: String = "GET",
        body: Data? = nil
    ) async throws -> T {
        guard !baseURL.isEmpty else { throw NetworkError.noBaseURL }
        guard let url = URL(string: "\(baseURL)\(path)") else { throw NetworkError.invalidURL }

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = sessionToken {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        req.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw NetworkError.invalidURL }

        if http.statusCode == 401 {
            KeychainHelper.shared.delete(key: "sessionToken")
            NotificationCenter.default.post(name: .sessionExpired, object: nil)
            throw NetworkError.unauthorized
        }

        guard (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw NetworkError.serverError(http.statusCode, msg)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingError(error)
        }
    }

    // MARK: - Auth

    func authStatus() async throws -> Bool {
        struct Status: Decodable { let authenticated: Bool }
        let s: Status = try await request(path: "/auth/status")
        return s.authenticated
    }

    func logout() async throws {
        struct Empty: Decodable {}
        let _: Empty? = try? await request(path: "/auth/logout", method: "POST")
        KeychainHelper.shared.delete(key: "sessionToken")
    }

    // MARK: - Devices

    func fetchDevices(platform: String? = nil) async throws -> DeviceListResponse {
        var path = "/devices"
        if let p = platform { path += "?platform=\(p)" }
        return try await request(path: path)
    }

    func fetchDevice(id: String) async throws -> ManagedDevice {
        return try await request(path: "/devices/\(id)")
    }

    // MARK: - Actions

    func syncDevice(id: String) async throws -> ActionResponse {
        return try await request(path: "/actions/\(id)/sync", method: "POST")
    }

    func restartDevice(id: String) async throws -> ActionResponse {
        return try await request(path: "/actions/\(id)/restart", method: "POST")
    }
}

extension Notification.Name {
    static let sessionExpired = Notification.Name("sessionExpired")
}
