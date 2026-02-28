import SwiftUI

struct SettingsView: View {
    @Environment(AuthViewModel.self) var authVM
    @Environment(\.dismiss) var dismiss
    @AppStorage("backendURL") private var backendURL = "http://localhost:8000"
    @State private var urlDraft = ""
    @State private var showSignOutConfirm = false

    private let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    private let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Backend URL")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("http://localhost:8000", text: $urlDraft)
                            .keyboardType(.URL)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    }
                } header: {
                    Text("Backend Configuration")
                } footer: {
                    Text("Point to your local or deployed FastAPI instance.")
                }

                Section("Account") {
                    Button(role: .destructive) {
                        showSignOutConfirm = true
                    } label: {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "\(version) (\(build))")
                    LabeledContent("Backend", value: backendURL)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        let trimmed = urlDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty { backendURL = trimmed }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear { urlDraft = backendURL }
            .alert("Sign Out?", isPresented: $showSignOutConfirm) {
                Button("Sign Out", role: .destructive) {
                    Task {
                        await authVM.signOut()
                        dismiss()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You will need to sign in again to access your devices.")
            }
        }
    }
}
