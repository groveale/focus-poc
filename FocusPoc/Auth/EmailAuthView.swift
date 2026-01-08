//
//  EmailAuthView.swift
//  FocusPoc
//
//  Created by Alex Grover on 08/01/2026.
//

import SwiftUI
import MSAL
import Combine

struct EmailAuthView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = EmailAuthViewModel()
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "envelope.circle.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.blue)
                    
                    Text("Welcome")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Sign in or sign up with your email")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                
                // Email input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Email Address")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    TextField("Enter your email", text: $viewModel.email)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.emailAddress)
                        .autocapitalization(.none)
                        .keyboardType(.emailAddress)
                        .disabled(viewModel.isLoading || viewModel.isSignedIn)
                }
                .padding(.horizontal)
                
                // Result/Status message
                if !viewModel.resultMessage.isEmpty {
                    Text(viewModel.resultMessage)
                        .font(.callout)
                        .foregroundStyle(viewModel.isError ? .red : .primary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                // Buttons
                if viewModel.isSignedIn {
                    Button(action: {
                        viewModel.signOut()
                    }) {
                        HStack {
                            Image(systemName: "arrow.right.square")
                            Text("Sign Out")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red)
                        .foregroundStyle(.white)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                } else {
                    VStack(spacing: 12) {
                        Button(action: {
                            viewModel.signIn()
                        }) {
                            HStack {
                                if viewModel.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Image(systemName: "arrow.right.circle.fill")
                                    Text("Sign In")
                                        .fontWeight(.semibold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(viewModel.email.isEmpty ? Color.gray : Color.blue)
                            .foregroundStyle(.white)
                            .cornerRadius(12)
                        }
                        .disabled(viewModel.email.isEmpty || viewModel.isLoading)
                        
                        Button(action: {
                            viewModel.signUp()
                        }) {
                            HStack {
                                if viewModel.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                                } else {
                                    Image(systemName: "person.badge.plus")
                                    Text("Sign Up")
                                        .fontWeight(.semibold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.clear)
                            .foregroundStyle(viewModel.email.isEmpty ? .gray : .blue)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(viewModel.email.isEmpty ? Color.gray : Color.blue, lineWidth: 2)
                            )
                        }
                        .disabled(viewModel.email.isEmpty || viewModel.isLoading)
                    }
                    .padding(.horizontal)
                }
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingVerifyCode) {
                VerifyCodeView(viewModel: viewModel)
            }
        }
        .onAppear {
            viewModel.retrieveCachedAccount()
        }
    }
}

// MARK: - Verify Code View
struct VerifyCodeView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var viewModel: EmailAuthViewModel
    @State private var code = ""
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "envelope.badge.shield.half.filled")
                        .font(.system(size: 60))
                        .foregroundStyle(.blue)
                    
                    Text("Verify Your Email")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Enter the verification code sent to your email")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                .padding(.horizontal)
                
                // Code input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Verification Code")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    TextField("Enter code", text: $code)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numberPad)
                        .font(.title3)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal)
                
                // Error message
                if let errorMessage = viewModel.verifyCodeError {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }
                
                // Submit button
                Button(action: {
                    viewModel.submitCode(code)
                }) {
                    HStack {
                        if viewModel.isVerifying {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Verify")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(code.isEmpty ? Color.gray : Color.blue)
                    .foregroundStyle(.white)
                    .cornerRadius(12)
                }
                .disabled(code.isEmpty || viewModel.isVerifying)
                .padding(.horizontal)
                
                // Resend button
                Button(action: {
                    viewModel.resendCode()
                }) {
                    Text("Resend Code")
                        .fontWeight(.medium)
                        .foregroundStyle(.blue)
                }
                .disabled(viewModel.isVerifying)
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        viewModel.cancelVerification()
                        dismiss()
                    }
                }
            }
            .onChange(of: viewModel.verificationCompleted) { _, completed in
                if completed {
                    dismiss()
                }
            }
        }
    }
}

// MARK: - View Model
@MainActor
class EmailAuthViewModel: ObservableObject {
    @Published var email = ""
    @Published var resultMessage = ""
    @Published var isError = false
    @Published var isLoading = false
    @Published var isSignedIn = false
    @Published var showingVerifyCode = false
    @Published var verifyCodeError: String?
    @Published var isVerifying = false
    @Published var verificationCompleted = false
    
    private var nativeAuth: MSALNativeAuthPublicClientApplication?
    private var accountResult: MSALNativeAuthUserAccountResult?
    
    // State holders for code verification callbacks
    private var currentSignUpCodeState: SignUpCodeRequiredState?
    private var currentSignInCodeState: SignInCodeRequiredState?
    
    init() {
        do {
            let config = try MSALNativeAuthPublicClientApplicationConfig(
                clientId: Configuration.clientId,
                tenantSubdomain: Configuration.tenantSubdomain,
                challengeTypes: [.OOB],
                
            )
            nativeAuth = try MSALNativeAuthPublicClientApplication(nativeAuthConfiguration: config)
        } catch {
            print("Unable to initialize MSAL \(error)")
            resultMessage = "Unable to initialize authentication: \(error.localizedDescription)"
            isError = true
        }
    }
    
    func signUp() {
        guard let nativeAuth = nativeAuth else { return }
        
        isLoading = true
        isError = false
        resultMessage = "Signing up..."
        
        let parameters = MSALNativeAuthSignUpParameters(username: email)
        nativeAuth.signUp(parameters: parameters, delegate: self)
    }
    
    func signIn() {
        guard let nativeAuth = nativeAuth else { return }
        
        isLoading = true
        isError = false
        resultMessage = "Signing in..."
        
        let parameters = MSALNativeAuthSignInParameters(username: email)
        parameters.scopes = Configuration.scopes
        nativeAuth.signIn(parameters: parameters, delegate: self)
    }
    
    func signOut() {
        accountResult?.signOut()
        accountResult = nil
        isSignedIn = false
        resultMessage = "Signed out"
        isError = false
    }
    
    func retrieveCachedAccount() {
        guard let nativeAuth = nativeAuth else { return }
        
        accountResult = nativeAuth.getNativeAuthUserAccount()
        if let accountResult = accountResult {
            print("Account found in cache: \(accountResult.account.homeAccountId?.identifier ?? "unknown")")
            
            let parameters = MSALNativeAuthGetAccessTokenParameters()
            parameters.scopes = Configuration.scopes
            accountResult.getAccessToken(parameters: parameters, delegate: self)
        } else {
            print("No account found in cache")
            isSignedIn = false
            resultMessage = ""
        }
    }
    
    func submitCode(_ code: String) {
        isVerifying = true
        verifyCodeError = nil
        
        if let state = currentSignUpCodeState {
            state.submitCode(code: code, delegate: self)
        } else if let state = currentSignInCodeState {
            state.submitCode(code: code, delegate: self)
        }
    }
    
    func resendCode() {
        verifyCodeError = nil
        
        if let state = currentSignUpCodeState {
            state.resendCode(delegate: self)
        } else if let state = currentSignInCodeState {
            state.resendCode(delegate: self)
        }
    }
    
    func cancelVerification() {
        currentSignUpCodeState = nil
        currentSignInCodeState = nil
        showingVerifyCode = false
        isLoading = false
        resultMessage = "Action cancelled"
    }
}

// MARK: - Sign Up Delegates
extension EmailAuthViewModel: SignUpStartDelegate {
    func onSignUpStartError(error: MSAL.SignUpStartError) {
        isLoading = false
        isError = true
        
        if error.isUserAlreadyExists {
            resultMessage = "Unable to sign up: User already exists"
        } else if error.isInvalidUsername {
            resultMessage = "Unable to sign up: Invalid email address"
        } else if error.isBrowserRequired {
            resultMessage = "Unable to sign up: Web authentication required"
        } else {
            resultMessage = "Error signing up: \(error.errorDescription ?? "Unknown error")"
        }
    }
    
    func onSignUpCodeRequired(
        newState: MSAL.SignUpCodeRequiredState,
        sentTo: String,
        channelTargetType: MSALNativeAuthChannelType,
        codeLength: Int
    ) {
        isLoading = false
        currentSignUpCodeState = newState
        showingVerifyCode = true
        resultMessage = "Email verification required"
    }
}

extension EmailAuthViewModel: SignUpVerifyCodeDelegate {
    func onSignUpVerifyCodeError(error: MSAL.VerifyCodeError, newState: MSAL.SignUpCodeRequiredState?) {
        isVerifying = false
        
        if error.isInvalidCode {
            verifyCodeError = "Invalid code. Please try again."
            currentSignUpCodeState = newState
        } else if error.isBrowserRequired {
            showingVerifyCode = false
            isError = true
            resultMessage = "Unable to sign up: Web authentication required"
        } else {
            showingVerifyCode = false
            isError = true
            resultMessage = "Error verifying code: \(error.errorDescription ?? "Unknown error")"
        }
    }
    
    func onSignUpCompleted(newState: MSAL.SignInAfterSignUpState) {
        isVerifying = false
        verificationCompleted = true
        resultMessage = "Signed up successfully!"
        
        let parameters = MSALNativeAuthSignInAfterSignUpParameters()
        newState.signIn(parameters: parameters, delegate: self)
    }
}

extension EmailAuthViewModel: SignUpResendCodeDelegate {
    func onSignUpResendCodeError(error: MSAL.ResendCodeError, newState: MSAL.SignUpCodeRequiredState?) {
        verifyCodeError = "Error resending code. Please try again."
    }
    
    func onSignUpResendCodeCodeRequired(
        newState: MSAL.SignUpCodeRequiredState,
        sentTo: String,
        channelTargetType: MSAL.MSALNativeAuthChannelType,
        codeLength: Int
    ) {
        currentSignUpCodeState = newState
        verifyCodeError = nil
    }
}

extension EmailAuthViewModel: SignInAfterSignUpDelegate {
    func onSignInAfterSignUpError(error: MSAL.SignInAfterSignUpError) {
        showingVerifyCode = false
        isError = true
        resultMessage = "Error signing in after sign up"
    }
}

// MARK: - Sign In Delegates
extension EmailAuthViewModel: SignInStartDelegate {
    func onSignInStartError(error: MSAL.SignInStartError) {
        isLoading = false
        isError = true
        
        if error.isUserNotFound || error.isInvalidUsername {
            resultMessage = "Invalid username or user not found"
        } else if error.isBrowserRequired {
            resultMessage = "Unable to sign in: Web authentication required"
        } else {
            resultMessage = "Error signing in: \(error.errorDescription ?? "Unknown error")"
        }
    }
    
    func onSignInCodeRequired(
        newState: MSAL.SignInCodeRequiredState,
        sentTo: String,
        channelTargetType: MSAL.MSALNativeAuthChannelType,
        codeLength: Int
    ) {
        isLoading = false
        currentSignInCodeState = newState
        showingVerifyCode = true
        resultMessage = "Email verification required"
    }
}

extension EmailAuthViewModel: SignInVerifyCodeDelegate {
    func onSignInVerifyCodeError(error: MSAL.VerifyCodeError, newState: MSAL.SignInCodeRequiredState?) {
        isVerifying = false
        
        if error.isInvalidCode {
            verifyCodeError = "Invalid code. Please try again."
            currentSignInCodeState = newState
        } else if error.isBrowserRequired {
            showingVerifyCode = false
            isError = true
            resultMessage = "Unable to sign in: Web authentication required"
        } else {
            showingVerifyCode = false
            isError = true
            resultMessage = "Error verifying code: \(error.errorDescription ?? "Unknown error")"
        }
    }
    
    func onSignInCompleted(result: MSAL.MSALNativeAuthUserAccountResult) {
        isVerifying = false
        verificationCompleted = true
        accountResult = result
        
        print("Signed in: \(result.account.username ?? "")")
        
        let parameters = MSALNativeAuthGetAccessTokenParameters()
        result.getAccessToken(parameters: parameters, delegate: self)
    }
}

extension EmailAuthViewModel: SignInResendCodeDelegate {
    func onSignInResendCodeError(error: MSAL.ResendCodeError, newState: MSAL.SignInCodeRequiredState?) {
        verifyCodeError = "Error resending code. Please try again."
    }
    
    func onSignInResendCodeCodeRequired(
        newState: MSAL.SignInCodeRequiredState,
        sentTo: String,
        channelTargetType: MSAL.MSALNativeAuthChannelType,
        codeLength: Int
    ) {
        currentSignInCodeState = newState
        verifyCodeError = nil
    }
}

// MARK: - Credentials Delegate
extension EmailAuthViewModel: CredentialsDelegate {
    func onAccessTokenRetrieveCompleted(result: MSALNativeAuthTokenResult) {
        showingVerifyCode = false
        isSignedIn = true
        isError = false
        resultMessage = "Signed in successfully!"
        print("Access Token: \(result.accessToken)")
        
        // Trigger auth service refresh so the entire app knows about the authenticated state
        Task {
            print("📢 EmailAuthView: Triggering AuthenticationService refresh after sign-in")
            await AuthenticationService.shared.initializeAuthentication()
        }
    }
    
    func onAccessTokenRetrieveError(error: MSAL.RetrieveAccessTokenError) {
        showingVerifyCode = false
        isError = true
        resultMessage = "Error retrieving access token: \(error.errorDescription ?? "Unknown error")"
    }
}

#Preview {
    EmailAuthView()
}
