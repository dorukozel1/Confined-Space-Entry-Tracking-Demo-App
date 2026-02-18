import Foundation

enum PermitStatus: String, Codable, CaseIterable, Identifiable {
    case draft
    case submitted
    case approved
    case closed
    case cancelled

    var id: String { rawValue }

    var allowedNextStatuses: [PermitStatus] {
        switch self {
        case .draft:
            return [.submitted, .cancelled]
        case .submitted:
            return [.approved, .cancelled]
        case .approved:
            return [.closed]
        case .closed, .cancelled:
            return []
        }
    }
}

struct SideAData: Codable {
    var date = Date()
    var time = ""
    var workToPerform = ""
    var entrySupervisor = ""
    var entrant = ""
    var attendant = ""
    var entrySupervisorTrained = false
    var entrantTrained = false
    var attendantTrained = false
    var tripod = false
    var harness = false
    var lifeline = false
    var ventilationBlower = false
    var twoWayRadio = false
    var directReadGasMeter = false
    var barricades = false
    var ppeRequired = false
    var entryEquipmentOther = ""
    var siteControlPlan = ""
    var communicationPlan = ""
    var rescuePlan = ""

    var isValid: Bool {
        !workToPerform.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !entrySupervisor.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !entrant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !attendant.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct GasLevelReading: Codable, Identifiable {
    var id = UUID()
    var depth = ""
    var o2 = ""
    var ex = ""
    var co = ""
    var h2s = ""
    var time = ""
}

struct SideBData: Codable {
    var electricalHazard = false
    var fallHazard = false
    var atmosphericHazard = false
    var mechanicalHazard = false
    var engulfmentFloodHazard = false
    var ppeAvailableDonned = false
    var hazardNotes = ""
    var freshAirCalibrationInitial = ""
    var readings: [GasLevelReading] = [
        GasLevelReading(depth: "Opening/Top"),
        GasLevelReading(depth: "Four Feet"),
        GasLevelReading(depth: "Eight Feet"),
        GasLevelReading(depth: "Twelve Feet"),
        GasLevelReading(depth: "Bottom")
    ]
}

struct Permit: Codable, Identifiable {
    var id: Int?
    var status: PermitStatus
    var approvalEmail: String?
    var createdAt: String?
    var sideA: SideAData
    var sideB: SideBData
}

struct PermitListItem: Codable, Identifiable {
    var id: Int
    var status: PermitStatus
    var createdAt: String?
    var workToPerform: String?
}

struct APIResponse<T: Codable>: Codable {
    var success: Bool
    var message: String
    var data: T?
}
