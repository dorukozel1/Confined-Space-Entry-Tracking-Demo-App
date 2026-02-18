import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                NavigationLink("Request Permit") {
                    RequestPermitFlowView()
                }
                .buttonStyle(HomeButtonStyle())

                NavigationLink("Load Permit") {
                    LoadPermitView()
                }
                .buttonStyle(HomeButtonStyle())
            }
            .padding()
            .navigationTitle("Home")
        }
    }
}

struct RequestPermitFlowView: View {
    @State private var sideA = SideAData()
    @State private var sideB = SideBData()
    @State private var submitStateMessage = ""
    @State private var isSubmitting = false
    @State private var showAlert = false
    @State private var submittedPermitID: Int?

    var body: some View {
        Form {
            Section("Step 1: General Permit Information") {
                NavigationLink("Fill Side A") {
                    SideAFormView(sideA: $sideA)
                }
                NavigationLink("Fill Side B") {
                    SideBFormView(sideB: $sideB)
                }
            }

            Section("Step 2: Review") {
                LabeledContent("Work to perform", value: sideA.workToPerform.isEmpty ? "Not provided" : sideA.workToPerform)
                LabeledContent("Entry supervisor", value: sideA.entrySupervisor.isEmpty ? "Not provided" : sideA.entrySupervisor)
                LabeledContent("Hazard notes", value: sideB.hazardNotes.isEmpty ? "Not provided" : sideB.hazardNotes)
            }

            Section {
                Button {
                    Task { await submitPermit() }
                } label: {
                    if isSubmitting {
                        ProgressView()
                    } else {
                        Text("Submit Permit")
                    }
                }
                .disabled(isSubmitting || !sideA.isValid)
            } footer: {
                if !sideA.isValid {
                    Text("Side A requires work to perform, entry supervisor, entrant, and attendant.")
                }
            }
        }
        .navigationTitle("Request Permit")
        .alert("Permit Submission", isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(submitStateMessage)
        }
        .overlay(alignment: .bottom) {
            if let id = submittedPermitID {
                Text("Permit #\(id) submitted")
                    .font(.footnote)
                    .padding(8)
                    .background(Color.green.opacity(0.2))
                    .cornerRadius(8)
                    .padding()
            }
        }
    }

    @MainActor
    private func submitPermit() async {
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            let permit = Permit(
                id: nil,
                status: .submitted,
                approvalEmail: nil,
                createdAt: nil,
                sideA: sideA,
                sideB: sideB
            )
            let response = try await PermitAPI.shared.createPermit(permit)
            if response.success {
                submittedPermitID = response.data?.id
                submitStateMessage = response.message
            } else {
                submitStateMessage = response.message
            }
        } catch {
            submitStateMessage = "Submit failed: \(error.localizedDescription)"
        }
        showAlert = true
    }
}

struct SideAFormView: View {
    @Binding var sideA: SideAData

    var body: some View {
        Form {
            Section("General Information") {
                DatePicker("Date", selection: $sideA.date, displayedComponents: .date)
                TextField("Time", text: $sideA.time)
                TextField("Work to perform", text: $sideA.workToPerform)
                TextField("Entry supervisor", text: $sideA.entrySupervisor)
                Toggle("Entry supervisor trained", isOn: $sideA.entrySupervisorTrained)
                TextField("Entrant", text: $sideA.entrant)
                Toggle("Entrant trained", isOn: $sideA.entrantTrained)
                TextField("Attendant", text: $sideA.attendant)
                Toggle("Attendant trained", isOn: $sideA.attendantTrained)
            }

            Section("Entry Equipment") {
                Toggle("Tripod", isOn: $sideA.tripod)
                Toggle("Harness", isOn: $sideA.harness)
                Toggle("Lifeline", isOn: $sideA.lifeline)
                Toggle("Ventilation/Blower", isOn: $sideA.ventilationBlower)
                Toggle("Two Way Radio", isOn: $sideA.twoWayRadio)
                Toggle("Direct Read Gas Meter", isOn: $sideA.directReadGasMeter)
                Toggle("Barricades", isOn: $sideA.barricades)
                Toggle("PPE required", isOn: $sideA.ppeRequired)
                TextField("Other equipment", text: $sideA.entryEquipmentOther)
            }

            Section("Plans") {
                TextField("Site control plan", text: $sideA.siteControlPlan)
                TextField("Communication plan", text: $sideA.communicationPlan)
                TextField("Rescue plan", text: $sideA.rescuePlan)
            }
        }
        .navigationTitle("Side A")
    }
}

struct SideBFormView: View {
    @Binding var sideB: SideBData

    var body: some View {
        Form {
            Section("Work Site Hazard Assessment") {
                Toggle("Electrical hazard", isOn: $sideB.electricalHazard)
                Toggle("Fall hazard", isOn: $sideB.fallHazard)
                Toggle("Atmospheric hazard", isOn: $sideB.atmosphericHazard)
                Toggle("Mechanical hazard", isOn: $sideB.mechanicalHazard)
                Toggle("Engulfment/Flood hazard", isOn: $sideB.engulfmentFloodHazard)
                Toggle("PPE available/donned", isOn: $sideB.ppeAvailableDonned)
                TextField("If yes above, describe", text: $sideB.hazardNotes)
                TextField("Fresh air calibration at site (initial)", text: $sideB.freshAirCalibrationInitial)
            }

            Section("Initial Test Acceptable") {
                Text("O2: 19.5-23.5%")
                Text("EX: Less than 10%")
                Text("CO: 35ppm")
                Text("H2S: 10ppm")
            }

            ForEach(sideB.readings.indices, id: \.self) { index in
                Section(sideB.readings[index].depth) {
                    TextField("O2", text: $sideB.readings[index].o2)
                    TextField("EX", text: $sideB.readings[index].ex)
                    TextField("CO", text: $sideB.readings[index].co)
                    TextField("H2S", text: $sideB.readings[index].h2s)
                    TextField("Time", text: $sideB.readings[index].time)
                }
            }
        }
        .navigationTitle("Side B")
    }
}

struct LoadPermitView: View {
    @StateObject private var store = PermitStore()

    var body: some View {
        List {
            if store.isLoading {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
            }

            if let error = store.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
            }

            ForEach(store.permits) { permit in
                NavigationLink {
                    PermitDetailView(permit: permit, store: store)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Permit #\(permit.id)")
                            .font(.headline)
                        Text("Status: \(permit.status.rawValue.capitalized)")
                            .font(.subheadline)
                        if let work = permit.workToPerform, !work.isEmpty {
                            Text(work).font(.caption)
                        }
                        if let created = permit.createdAt {
                            Text(created).font(.caption2)
                        }
                    }
                }
            }
        }
        .navigationTitle("Load Permit")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Refresh") {
                    Task { await store.loadPermits() }
                }
            }
        }
        .task {
            await store.loadPermits()
        }
    }
}

struct PermitDetailView: View {
    let permit: PermitListItem
    @ObservedObject var store: PermitStore
    @State private var approvalEmail = ""
    @State private var permitDetail: Permit?
    @State private var detailError: String?
    @State private var isLoadingDetail = false
    @State private var currentStatus: PermitStatus

    init(permit: PermitListItem, store: PermitStore) {
        self.permit = permit
        _store = ObservedObject(wrappedValue: store)
        _currentStatus = State(initialValue: permit.status)
    }

    var body: some View {
        Form {
            Section("Permit") {
                LabeledContent("ID", value: "\(permit.id)")
                LabeledContent("Status", value: currentStatus.rawValue.capitalized)
                LabeledContent("Created", value: permit.createdAt ?? "Unknown")
                if let work = permit.workToPerform {
                    LabeledContent("Work", value: work)
                }
            }

            if isLoadingDetail {
                Section {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                }
            }

            if let detailError {
                Section("Detail Error") {
                    Text(detailError)
                        .foregroundStyle(.red)
                }
            }

            if let detail = permitDetail {
                Section("Side A Snapshot") {
                    LabeledContent("Supervisor", value: detail.sideA.entrySupervisor)
                    LabeledContent("Entrant", value: detail.sideA.entrant)
                    LabeledContent("Attendant", value: detail.sideA.attendant)
                }

                Section("Side B Snapshot") {
                    LabeledContent("Hazards", value: detail.sideB.hazardNotes.isEmpty ? "None" : detail.sideB.hazardNotes)
                    LabeledContent("Fresh Air Calibration", value: detail.sideB.freshAirCalibrationInitial.isEmpty ? "Not provided" : detail.sideB.freshAirCalibrationInitial)
                }
            }

            Section("Status Actions") {
                TextField("Approver email", text: $approvalEmail)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if currentStatus.allowedNextStatuses.isEmpty {
                    Text("No further actions available for this permit.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(currentStatus.allowedNextStatuses, id: \.self) { nextStatus in
                        Button(actionLabel(for: nextStatus), role: nextStatus == .cancelled ? .destructive : nil) {
                            Task {
                                await applyStatusChange(to: nextStatus)
                            }
                        }
                        .disabled(disableAction(for: nextStatus))
                    }
                }
            }
        }
        .navigationTitle("Permit Detail")
        .task {
            await loadPermitDetail()
        }
    }

    @MainActor
    private func loadPermitDetail() async {
        isLoadingDetail = true
        defer { isLoadingDetail = false }
        do {
            let response = try await PermitAPI.shared.fetchPermit(id: permit.id)
            if response.success {
                permitDetail = response.data
                detailError = nil
                currentStatus = response.data?.status ?? currentStatus
                if approvalEmail.isEmpty {
                    approvalEmail = response.data?.approvalEmail ?? ""
                }
            } else {
                detailError = response.message
            }
        } catch {
            detailError = "Unable to load permit detail: \(error.localizedDescription)"
        }
    }

    private func disableAction(for status: PermitStatus) -> Bool {
        if status == .submitted || status == .approved {
            return !Validation.isValidEmail(approvalEmail)
        }
        return false
    }

    private func actionLabel(for status: PermitStatus) -> String {
        switch status {
        case .submitted:
            return "Mark as Submitted"
        case .approved:
            return "Approve"
        case .closed:
            return "Close Permit"
        case .cancelled:
            return "Cancel Permit"
        case .draft:
            return "Set as Draft"
        }
    }

    @MainActor
    private func applyStatusChange(to status: PermitStatus) async {
        let email = (status == .submitted || status == .approved) ? approvalEmail : nil
        if let updated = await store.updateStatus(id: permit.id, status: status, approvalEmail: email) {
            currentStatus = updated.status
            detailError = nil
        } else if let message = store.errorMessage {
            detailError = message
        }
    }
}

struct HomeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity, minHeight: 56)
            .font(.headline)
            .foregroundColor(.white)
            .background(configuration.isPressed ? Color.green.opacity(0.75) : Color.green)
            .cornerRadius(12)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
