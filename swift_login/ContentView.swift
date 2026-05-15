//
//  ContentView.swift
//  swift_login
//
//  Created by KalaiSelvi on 13/05/26.
//

import SwiftUI
import LocalAuthentication

private enum PasswordValidator {
    static let requirements = "Use 8+ characters with uppercase, lowercase, number, and symbol."

    static func isStrong(_ password: String) -> Bool {
        password.count >= 8 &&
        password.range(of: "[A-Z]", options: .regularExpression) != nil &&
        password.range(of: "[a-z]", options: .regularExpression) != nil &&
        password.range(of: "[0-9]", options: .regularExpression) != nil &&
        password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil
    }
}

struct ContentView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var isPasswordVisible = false
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isSignedIn = false

    @State private var isShowingCreateAccount = false
    @State private var registeredEmail: String? = nil
    @State private var registeredPassword: String? = nil

    @State private var isShowingForgotPassword = false

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [.blue.opacity(0.15), .purple.opacity(0.15)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.tint)

                        Text("Welcome Back")
                            .font(.largeTitle.bold())

                        Text("Sign in to continue")
                            .foregroundStyle(.secondary)
                    }

                    formFields

                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.footnote)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    Button(action: signIn) {
                        HStack {
                            if isLoading {
                                ProgressView()
                            }
                            Text("Sign In")
                                .bold()
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canSubmit || isLoading)

                    Divider()

                    VStack(spacing: 8) {
                        Button("Create Account") {
                            isShowingCreateAccount = true
                        }

                        Button("Forgot Password?") {
                            isShowingForgotPassword = true
                        }
                    }
                    .tint(.secondary)

                    Spacer()
                }
                .padding()
                .navigationTitle("Login")

                if isLoading {
                    ProgressView()
                        .controlSize(.large)
                }
            }
            .sheet(isPresented: $isSignedIn) {
                SignedInView {
                    isSignedIn = false
                }
            }
            .sheet(isPresented: $isShowingCreateAccount) {
                CreateAccountSheet(
                    isPresented: $isShowingCreateAccount,
                    registeredEmail: $registeredEmail,
                    registeredPassword: $registeredPassword
                ) { message in
                    errorMessage = message
                }
            }
            .sheet(isPresented: $isShowingForgotPassword) {
                ForgotPasswordSheet(
                    isPresented: $isShowingForgotPassword,
                    registeredEmail: $registeredEmail,
                    registeredPassword: $registeredPassword
                ) { message in
                    errorMessage = message
                }
            }
        }
    }

    private var formFields: some View {
        VStack(spacing: 16) {
            TextField("Email", text: $email)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))

            HStack {
                if isPasswordVisible {
                    TextField("Password", text: $password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .privacySensitive()
                } else {
                    SecureField("Password", text: $password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .privacySensitive()
                }

                Button {
                    isPasswordVisible.toggle()
                } label: {
                    Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                }
            }
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
    }

    private var canSubmit: Bool {
        isValidEmail(email) && password.count >= 8
    }

    private func isValidEmail(_ value: String) -> Bool {
        let pattern = "^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$"
        return value.range(
            of: pattern,
            options: [.regularExpression, .caseInsensitive]
        ) != nil
    }

    private func signIn() {
        errorMessage = nil

        guard canSubmit else {
            errorMessage = "Enter valid email and password (minimum 8 characters)"
            return
        }

        isLoading = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isLoading = false

            if let regEmail = registeredEmail,
               let regPassword = registeredPassword,
               regEmail.lowercased() == email.lowercased(),
               regPassword == password {

                password = ""
                isSignedIn = true
            } else {
                errorMessage = "Invalid credentials"
            }
        }
    }
}

struct SignedInView: View {
    var onSignOut: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.green)

                Text("Successfully Signed In")
                    .font(.title.bold())

                Button("Sign Out") {
                    onSignOut()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
    }
}

struct PasswordEntryField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        TextField(title, text: passwordText)
            .keyboardType(.asciiCapable)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(true)
            .privacySensitive()
    }

    private var passwordText: Binding<String> {
        Binding(
            get: {
                String(repeating: "*", count: text.count)
            },
            set: { newValue in
                updateHiddenPassword(with: newValue)
            }
        )
    }

    private func updateHiddenPassword(with maskedValue: String) {
        if maskedValue.count > text.count {
            let insertedCount = maskedValue.count - text.count
            text += String(maskedValue.suffix(insertedCount))
        } else if maskedValue.count < text.count {
            text = String(text.prefix(maskedValue.count))
        }
    }
}

struct CreateAccountSheet: View {
    @Binding var isPresented: Bool
    @Binding var registeredEmail: String?
    @Binding var registeredPassword: String?

    var showSuccess: (String) -> Void

    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Email") {
                    TextField("Enter Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                }

                Section("Password") {
                    PasswordEntryField(
                        title: "Enter Password",
                        text: $password
                    )

                    PasswordEntryField(
                        title: "Confirm Password",
                        text: $confirmPassword
                    )

                    Text(PasswordValidator.requirements)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
            .navigationTitle("Create Account")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Register") {
                        register()
                    }
                }

                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
        }
    }

    var canSubmit: Bool {
        email.contains("@") &&
        PasswordValidator.isStrong(password) &&
        password == confirmPassword
    }

    func register() {
        guard email.contains("@") else {
            errorMessage = "Enter a valid email address"
            return
        }

        guard PasswordValidator.isStrong(password) else {
            errorMessage = PasswordValidator.requirements
            return
        }

        guard password == confirmPassword else {
            errorMessage = "Password and confirm password must match"
            return
        }

        registeredEmail = email
        registeredPassword = password
        isPresented = false
        showSuccess("Account created successfully!")
    }
}

struct ForgotPasswordSheet: View {
    @Binding var isPresented: Bool
    @Binding var registeredEmail: String?
    @Binding var registeredPassword: String?

    var showSuccess: (String) -> Void

    @State private var email = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Registered Email") {
                    TextField("Enter Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                }

                Section("New Password") {
                    PasswordEntryField(
                        title: "New Password",
                        text: $newPassword
                    )

                    PasswordEntryField(
                        title: "Confirm Password",
                        text: $confirmPassword
                    )

                    Text(PasswordValidator.requirements)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
            .navigationTitle("Reset Password")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Reset") {
                        resetPassword()
                    }
                }

                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
        }
    }

    var canSubmit: Bool {
        email.contains("@") &&
        PasswordValidator.isStrong(newPassword) &&
        newPassword == confirmPassword
    }

    func resetPassword() {
        guard let regEmail = registeredEmail,
              regEmail.lowercased() == email.lowercased() else {
            errorMessage = "Email not found"
            return
        }

        guard PasswordValidator.isStrong(newPassword) else {
            errorMessage = PasswordValidator.requirements
            return
        }

        guard newPassword == confirmPassword else {
            errorMessage = "Password and confirm password must match"
            return
        }

        registeredPassword = newPassword
        isPresented = false
        showSuccess("Password reset successful!")
    }
}

#Preview {
    ContentView()
}
