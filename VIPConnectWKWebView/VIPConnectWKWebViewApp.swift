//
//  VIPConnectWKWebViewApp.swift
//
//  Created by Pavilion Payments
//

import SwiftUI

@main
struct VIPConnectWKWebViewApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    // The patron's bank app brings them back here through the bank-return Universal Link.
                    // VIP Connect is still running underneath; only the bank's sign-in window needs closing.
                    if AppConfig.matches(url, AppConfig.bankReturnURL) {
                        print("Bank-return link received")
                        NotificationCenter.default.post(name: .vipConnectBankReturn, object: nil)
                    }
                }
        }
    }
}

extension Notification.Name {
    /// Posted when the bank-return Universal Link opens the app.
    static let vipConnectBankReturn = Notification.Name("vipConnectBankReturn")
}
