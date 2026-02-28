import SwiftUI

struct LoginView: View {
    @Environment(AuthViewModel.self) var authVM

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 72, weight: .thin))
                    .foregroundStyle(.blue)

                Text("Intune Dashboard")
                    .font(.largeTitle.bold())

                Text("Manage your Microsoft Intune devices")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            VStack(spacing: 16) {
                if let error = authVM.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                        .multilineTextAlignment(.center)
                }

                Button {
                    authVM.signIn()
                } label: {
                    HStack(spacing: 10) {
                        if authVM.isLoading {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "person.badge.key")
                        }
                        Text("Sign in with Microsoft")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(authVM.isLoading)
                .padding(.horizontal, 32)
            }

            Spacer()
                .frame(height: 40)
        }
        .padding()
    }
}
