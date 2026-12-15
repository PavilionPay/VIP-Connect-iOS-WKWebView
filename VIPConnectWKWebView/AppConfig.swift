//
//  AppConfig.swift
//
//  Created by Pavilion Payments
//

import Foundation

enum AppConfig {
    /// Where VIP Connect goes when the session ends. Sent as `returnURL` when the session is created, and
    /// intercepted by `VIPConnectWebView`, so the page is never loaded. Use a scheme unique to your app.
    static let returnURL = URL(string: "closevip://done")!

    /// The Universal Link that brings the patron back from their bank's app, passed to VIP Connect as
    /// `finicityRedirectUrl`. Built from Config/App.xcconfig (through Info.plist).
    static let bankReturnURL: URL = {
        let host = Bundle.main.object(forInfoDictionaryKey: "VIPBankReturnHost") as? String ?? ""
        let path = Bundle.main.object(forInfoDictionaryKey: "VIPBankReturnPath") as? String ?? ""
        return URL(string: "https://\(host)\(path)")!
    }()

    /// True when `url` is `target`: same scheme, host and path. VIP Connect and the bank add a query string
    /// (for example `?transactionId=…` or `?redirectedFrom=…`), so the query is ignored.
    static func matches(_ url: URL, _ target: URL) -> Bool {
        func path(_ u: URL) -> String {
            var p = URLComponents(url: u, resolvingAgainstBaseURL: false)?.path ?? ""
            while p.hasSuffix("/") { p.removeLast() }
            return p
        }
        return url.scheme?.lowercased() == target.scheme?.lowercased()
            && url.host?.lowercased() == target.host?.lowercased()
            && path(url) == path(target)
    }
}
