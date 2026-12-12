
import SwiftUI
import Supabase

struct AuthScreen: View {
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isSignUp = false
    @State private var showMessage = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 30) {

                        Spacer(minLength: 45)
                        
                        VStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 25)
                                    .fill(Color.accentColor)
                                    .frame(width: 76, height: 76)

                                Image(systemName: "bubble.left.and.bubble.right.fill")
                                    .font(.system(size: 29, weight: .semibold))
                                    .foregroundStyle(.white)
                            }

                            Text("MAX")
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                .tracking(3)

                            Text(
                                isSignUp
                                ? "Create your account and start connecting."
                                : "Your conversations, all in one place."
                            )
                            .font(.system(size: 15))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        }

                        VStack(alignment: .leading, spacing: 20) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Email")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.secondary)

                                HStack(spacing: 12) {
                                    Image(systemName: "envelope")
                                        .foregroundStyle(.secondary)
                                        .frame(width: 20)

                                    TextField("Enter your email", text: $email)
                                        .textContentType(.emailAddress)
                                        .keyboardType(.emailAddress)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .font(.system(size: 16))
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 56)
                                .background(
                                    Color(uiColor: .secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 16)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: 16)
                                        .strokeBorder(
                                            Color.primary.opacity(0.06),
                                            lineWidth: 1
                                        )
                                }
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Password")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.secondary)

                                HStack(spacing: 12) {
                                    Image(systemName: "lock")
                                        .foregroundStyle(.secondary)
                                        .frame(width: 20)

                                    SecureField("Enter your password", text: $password)
                                        .textContentType(
                                            isSignUp ? .newPassword : .password
                                        )
                                        .font(.system(size: 16))
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 56)
                                .background(
                                    Color(uiColor: .secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 16)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: 16)
                                        .strokeBorder(
                                            Color.primary.opacity(0.06),
                                            lineWidth: 1
                                        )
                                }
                            }

                            Button {
                                Task {
                                    await submit()
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    if isLoading {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Text(isSignUp ? "Create account" : "Sign in")
                                            .font(.system(size: 16, weight: .semibold))

                                        Image(systemName: "arrow.right")
                                            .font(.system(size: 14, weight: .semibold))
                                    }
                                }
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(
                                    Color.accentColor,
                                    in: RoundedRectangle(cornerRadius: 17)
                                )
                            }
                            .disabled(email.isEmpty || password.isEmpty || isLoading)
                            .opacity(
                                email.isEmpty || password.isEmpty ? 0.65 : 1
                            )
                            .padding(.top, 5)
                        }
                        .padding(22)
                        .background(
                            Color(uiColor: .secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 25)
                        )

                        Button {
                            isSignUp.toggle()
                            errorMessage = nil
                        } label: {
                            HStack(spacing: 5) {
                                Text(
                                    isSignUp
                                    ? "Already have an account?"
                                    : "Don't have an account?"
                                )
                                .foregroundStyle(.secondary)

                                Text(isSignUp ? "Sign in" : "Sign up")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.accentColor)
                            }
                            .font(.system(size: 14))
                        }

                        Spacer(minLength: 35)
                    }
                    .padding(.horizontal, 24)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .alert(
                isSignUp ? "Registration" : "Sign In",
                isPresented: $showMessage
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func submit() async {
        isLoading = true
        defer { isLoading = false }

        errorMessage = nil

        let normalizedEmail = email.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).lowercased()

        do {
            if isSignUp {
                let response = try await supabase.auth.signUp(
                    email: normalizedEmail,
                    password: password
                )

                if response.session == nil {
                    errorMessage = "Account created! Please check your email to confirm your account."
                    showMessage = true
                }
            } else {
                try await supabase.auth.signIn(
                    email: normalizedEmail,
                    password: password
                )
            }
        } catch {
            errorMessage = error.localizedDescription
            showMessage = true
        }
    }
}
