//
//  VIPConnectWebView.swift
//
//  Created by Pavilion Payments
//
//  Hosts VIP Connect in a WKWebView. Everything a WKWebView host needs is in this file:
//
//  1. The returnURL:   VIP Connect ends a session by navigating to your returnURL. Catch it and close the view.
//  2. The bank window: when the patron adds a bank account, Finicity opens the bank's sign-in in a new window
//                      (window.open). A WKWebView shows nothing for that unless you create the window yourself.
//  3. The bank return: the bank window is finished when it reaches your bank-return link, either inside the
//                      window (bank signed in on a web page) or as a Universal Link that opens your app (bank
//                      signed in through its own app). Either way, close the bank window. VIP Connect is still
//                      running in the page underneath and carries on by itself.
//

import SwiftUI
import WebKit

struct VIPConnectWebView: UIViewRepresentable {
    let url: URL
    /// Called when VIP Connect navigates to `AppConfig.returnURL`, with the full url it navigated to.
    let onReturnURL: (URL) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onReturnURL: onReturnURL)
    }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        context.coordinator.show(webView, in: container)
        webView.load(URLRequest(url: url))
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private let onReturnURL: (URL) -> Void
        private weak var container: UIView?
        private var bankWindow: WKWebView?
        private var bankReturnObserver: NSObjectProtocol?

        init(onReturnURL: @escaping (URL) -> Void) {
            self.onReturnURL = onReturnURL
            super.init()
            // 3b. The bank's app opened the bank-return Universal Link (see VIPConnectWKWebViewApp.swift).
            bankReturnObserver = NotificationCenter.default.addObserver(
                forName: .vipConnectBankReturn, object: nil, queue: .main
            ) { [weak self] _ in
                self?.closeBankWindow()
            }
        }

        deinit {
            if let bankReturnObserver { NotificationCenter.default.removeObserver(bankReturnObserver) }
        }

        /// Adds a web view to the screen, on top of anything already shown, and makes this object its delegate.
        func show(_ webView: WKWebView, in container: UIView) {
            webView.navigationDelegate = self
            webView.uiDelegate = self
            webView.frame = container.bounds
            webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            container.addSubview(webView)
            self.container = container
        }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url else { return decisionHandler(.allow) }

            // 1. The session is over.
            if AppConfig.matches(url, AppConfig.returnURL) {
                decisionHandler(.cancel)
                onReturnURL(url)
                return
            }

            // 3a. The bank window reached the bank-return link. A WKWebView doesn't open Universal Links, so
            //     without this the link would load as a web page.
            if AppConfig.matches(url, AppConfig.bankReturnURL) {
                decisionHandler(.cancel)
                print("Bank-return link reached in the bank window")
                closeBankWindow()
                return
            }

            decisionHandler(.allow)
        }

        // 2. Finicity opens the bank's sign-in with window.open. Return a web view built from the configuration
        //    WebKit gives you (it links the two windows), and show it over VIP Connect.
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            guard let container else { return nil }
            closeBankWindow()
            let window = WKWebView(frame: .zero, configuration: configuration)
            show(window, in: container)
            bankWindow = window
            return window
        }

        // The page closed its own window (window.close).
        func webViewDidClose(_ webView: WKWebView) {
            if webView === bankWindow { closeBankWindow() }
        }

        private func closeBankWindow() {
            guard let bankWindow else { return }
            print("Closing the bank window")
            bankWindow.removeFromSuperview()
            self.bankWindow = nil
        }
    }
}
