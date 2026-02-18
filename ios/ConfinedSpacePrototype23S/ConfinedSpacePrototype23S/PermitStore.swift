import Foundation

@MainActor
final class PermitStore: ObservableObject {
    @Published var permits: [PermitListItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func loadPermits() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let response = try await PermitAPI.shared.fetchPermits()
            if response.success {
                permits = response.data ?? []
                errorMessage = nil
            } else {
                errorMessage = response.message
            }
        } catch {
            errorMessage = "Unable to load permits: \(error.localizedDescription)"
        }
    }

    func updateStatus(id: Int, status: PermitStatus, approvalEmail: String? = nil) async -> PermitListItem? {
        do {
            let response = try await PermitAPI.shared.updatePermitStatus(id: id, status: status, approvalEmail: approvalEmail)
            if response.success {
                await loadPermits()
                errorMessage = nil
                return response.data
            }
            errorMessage = response.message
            return nil
        } catch {
            errorMessage = "Unable to update permit: \(error.localizedDescription)"
            return nil
        }
    }
}
