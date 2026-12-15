//
//  ContentView.swift
//
//  Created by Pavilion Payments
//

import SwiftUI

struct ContentView: View {
    /// The VIP Connect session being shown, or nil.
    @State private var session: VIPConnectSession?
    @State private var isLoading = false
    @State private var message = ""
    /// The patron for the next session: one already enrolled, or a new one who enrolls in the session.
    @State private var patronType: PatronType = .existing
    /// For an existing patron: a test SSN Pavilion gave you. Empty uses the built-in test patron.
    /// Masked, never logged and never saved.
    @State private var testSSN = ""

    var body: some View {
        VStack(spacing: 24) {
            Text("VIP Connect WKWebView Sample")
                .font(.title2)
            Picker("Patron", selection: $patronType) {
                Text("Existing patron").tag(PatronType.existing)
                Text("New patron").tag(PatronType.new)
            }
            .pickerStyle(.segmented)
            .disabled(isLoading)
            .onChange(of: patronType) { _ in testSSN = "" }
            if patronType == .existing {
                // The test SSN only applies to an existing patron; a new patron gets a generated test ID number.
                SecureField("Test SSN (optional)", text: $testSSN)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .textFieldStyle(.roundedBorder)
                    .disabled(isLoading)
            }
            Button("Launch VIP Connect") {
                Task { await launch() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isLoading)
            Text(message)
                .multilineTextAlignment(.center)
        }
        .padding()
        .fullScreenCover(item: $session) { session in
            NavigationStack {
                VIPConnectWebView(url: session.url) { _ in
                    // VIP Connect reached the returnURL: the session is over (see "How a session ends" in README.md)
                    self.session = nil
                    message = "VIP Connect session ended"
                    print(message)
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") {
                            self.session = nil
                            message = "VIP Connect closed"
                            print(message)
                        }
                    }
                }
            }
        }
    }

    private func launch() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let sessionId = try await OperatorServer.getPatronSession(patronType: patronType, transactionType: "deposit", testSSN: testSSN)
            message = ""
            session = VIPConnectSession(url: OperatorServer.createPatronSessionUrl(transactionType: "deposit", sessionId: sessionId))
        } catch {
            message = error.localizedDescription
        }
    }
}

struct VIPConnectSession: Identifiable {
    let id = UUID()
    let url: URL
}
