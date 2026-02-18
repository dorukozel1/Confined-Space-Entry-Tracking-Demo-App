import Foundation

struct PermitAPI {
    static let shared = PermitAPI()

    // Update with your deployed backend path.
    private let baseURL = "https://danilori.host.dartmouth.edu"
    // Set this value to match APP_API_KEY on your backend.
    private let apiKey: String? = nil

    func createPermit(_ permit: Permit) async throws -> APIResponse<Permit> {
        try await request(path: "/create_permit.php", method: "POST", body: permit)
    }

    func fetchPermits() async throws -> APIResponse<[PermitListItem]> {
        try await requestWithoutBody(path: "/list_permits.php", method: "GET")
    }

    func fetchPermit(id: Int) async throws -> APIResponse<Permit> {
        try await requestWithoutBody(path: "/get_permit.php?id=\(id)", method: "GET")
    }

    func updatePermitStatus(id: Int, status: PermitStatus, approvalEmail: String?) async throws -> APIResponse<PermitListItem> {
        struct UpdateBody: Codable {
            let id: Int
            let status: PermitStatus
            let approvalEmail: String?
        }
        return try await request(
            path: "/update_permit_status.php",
            method: "POST",
            body: UpdateBody(id: id, status: status, approvalEmail: approvalEmail)
        )
    }

    private func request<B: Codable, T: Codable>(path: String, method: String, body: B?) async throws -> APIResponse<T> {
        guard let url = URL(string: baseURL + path) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        addAuthHeaders(to: &request)
        if let body {
            request.httpBody = try JSONEncoder().encode(body)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(APIResponse<T>.self, from: data)
    }

    private func requestWithoutBody<T: Codable>(path: String, method: String) async throws -> APIResponse<T> {
        guard let url = URL(string: baseURL + path) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        addAuthHeaders(to: &request)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(APIResponse<T>.self, from: data)
    }

    private func addAuthHeaders(to request: inout URLRequest) {
        guard let apiKey, !apiKey.isEmpty else { return }
        request.setValue(apiKey, forHTTPHeaderField: "X-APP-API-KEY")
    }
}
