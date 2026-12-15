//
//  AppConfig.swift
//
//  Created by Pavilion Payments
//

import Foundation

enum AppConfig {
    /// `OperatorServer.returnURL`: where VIP Connect goes when the session ends. Intercepted by
    /// `VIPConnectWebView`, so the page is never loaded.
    static let returnURL = URL(string: OperatorServer.returnURL)!

    /// `OperatorServer.bankReturnURL`: the Universal Link that brings the patron back from their bank's app,
    /// passed to VIP Connect as `finicityRedirectUrl` and `plaidRedirectUrl`. Intercepted when the bank window
    /// reaches it, because a WKWebView doesn't open Universal Links.
    static let bankReturnURL = URL(string: OperatorServer.bankReturnURL)!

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
