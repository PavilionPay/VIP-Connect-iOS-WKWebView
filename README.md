# VIP Connect SDK Integration for iOS: WKWebView

This repository contains a sample application that hosts the VIP Connect SDK in a `WKWebView`.

> **Use `ASWebAuthenticationSession` instead if you can.** Pavilion recommends the
> [VIP-Connect-iOS-Example](https://github.com/PavilionPay/VIP-Connect-iOS-Example) sample for every app. This sample exists only for apps
> that cannot use a browser session, and it carries the limits listed below. Apart from the view that hosts VIP Connect, the two samples are
> the same: the same calls to Pavilion's API and the same VIP Connect url and parameters (`OperatorServer.swift` is identical in both).

More instructions about the VIP Connect SDK can be found in our [main documentation](https://developer.vippreferred.com/).

## Choose your host first

| Host | Sample | When to use it |
|---|---|---|
| `ASWebAuthenticationSession` | [VIP-Connect-iOS-Example](https://github.com/PavilionPay/VIP-Connect-iOS-Example) | **Recommended.** Works with both bank-connection providers |
| `WKWebView` | This repository | **Strongly not recommended.** Only if your app cannot use a browser session at all. Tested with Finicity only |

Read these limits before you choose a `WKWebView`:

- **Plaid is not tested in a WebView.** Pavilion connects bank accounts through Finicity or Plaid, and your operator is configured for one of
  them. Like the other sample, this one passes the bank-return link as both `finicityRedirectUrl` and `plaidRedirectUrl`, but only Finicity
  has been tested here. Plaid says "Using webviews to present Link is deprecated" ([Plaid](https://plaid.com/docs/link/webview/)). If your
  operator is on Plaid, use the `ASWebAuthenticationSession` sample. Ask your Pavilion Payments representative which provider your operator uses.
- **Bank sign-in in WebViews.** Mastercard (Finicity) says the bank's OAuth sign-in should open in a secure container "as we don't support
  WebViews for OAuth process" ([Mastercard](https://developer.mastercard.com/open-finance-us/documentation/connect/integrating/non-sdk/non-sdk-ios/)),
  and some banks restrict sign-in from WebViews. This sample has been tested with Finicity's test bank only (see [What was tested](#what-was-tested)).
  Test your patrons' main banks before you ship.

## How it works

You [create a patron session](https://developer.vippreferred.com/Resources/API%20Library/patron-session-existing), then load the VIP Connect
url in a `WKWebView`. A `WKWebView` needs three things that a browser session does for you. All three are in `VIPConnectWebView.swift`:

| | What happens | What your app does |
|---|---|---|
| 1. The session ends | VIP Connect navigates to your `returnURL` | Catch it in `decidePolicyFor`, cancel the navigation and close the view |
| 2. The patron adds a bank account | Finicity opens the bank's sign-in in a new window (`window.open`) | Create the window in `createWebViewWith` and show it over VIP Connect |
| 3. The bank sign-in finishes | The bank window, or the bank's app, goes to your bank-return link | Close the bank window. VIP Connect carries on by itself underneath |

Step 3 depends on where the bank signs the patron in:

| Patron's situation | What happens | What your app needs |
|---|---|---|
| The bank signs in on a web page (the bank has no app, or its app is not installed) | Sign-in happens in the bank window. At the end the window goes to your bank-return link | Catch the link in `decidePolicyFor` and close the window. A `WKWebView` does not open Universal Links, so without this the link loads as a page (often a "404 Not Found") |
| The bank's app is installed and the bank uses it for sign-in | iOS switches to the bank's app. After the patron approves, the bank's app opens your bank-return link, which brings them back to your app | A Universal Link your app claims. When it arrives (`onOpenURL`), close the bank window, or the patron sees the bank's sign-in page again |

You cannot choose to support only the first case: any patron whose bank has its own app can be in the second.

## Configure your app

The bank-return link has to be a Universal Link on a domain you control, claimed by your app. Three values must match each other. They are
all in `Config/App.xcconfig`:

| Setting | Example | What it is |
|---|---|---|
| `PRODUCT_BUNDLE_IDENTIFIER` | `com.yourcompany.yourapp` | Your app's bundle ID |
| `DEVELOPMENT_TEAM` | `ABCDE12345` | Your Apple Team ID. With the bundle ID it makes your app ID, `ABCDE12345.com.yourcompany.yourapp` |
| `VIP_BANK_RETURN_HOST` and `VIP_BANK_RETURN_PATH` | `www.yourdomain.com` and `/vip-connect/bank-return` | Your bank-return link, `https://www.yourdomain.com/vip-connect/bank-return`. The page does not need to exist |

Put your values in `Config/App.xcconfig`, or copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` (ignored by git) and put them
there. The project uses them for:

- **The bundle ID and team** used to sign the app.
- **The Associated Domains entitlement**, `applinks:<VIP_BANK_RETURN_HOST>`, in `VIPConnectWKWebView.entitlements`.
- **`finicityRedirectUrl` and `plaidRedirectUrl`**, both set to the bank-return link and added to the VIP Connect url in `OperatorServer.swift`
  (`createPatronSessionUrl`). VIP Connect uses the one that matches your operator's provider and ignores the other.

Then register the link:

1. **List your app in your domain's association file.** Serve `https://<VIP_BANK_RETURN_HOST>/.well-known/apple-app-site-association` over
   https, with no redirects, as JSON:

   ```json
   {
     "applinks": {
       "details": [
         {
           "appIDs": ["ABCDE12345.com.yourcompany.yourapp"],
           "components": [{ "/": "/vip-connect/*" }]
         }
       ]
     }
   }
   ```

   See Apple's [Supporting associated domains](https://developer.apple.com/documentation/xcode/supporting-associated-domains).
2. **Turn on Associated Domains** for your app ID in your Apple Developer account. With automatic signing, Xcode does this when it signs the app.
3. **Give the link to your Pavilion Payments representative.** Plaid only accepts links that have been registered with it, and Pavilion does
   that registration. Finicity needs no registration.
4. **Give each build its own path.** If two installed apps claim the same path on the same domain, iOS opens only one of them, and it may
   not be yours. This includes your own test and production builds.

## How a session ends

| What the patron does | What VIP Connect does | What the sample does |
|---|---|---|
| Completes the transaction | Navigates to your `returnURL` | Closes VIP Connect and shows "VIP Connect session ended" |
| Taps **Cancel Deposit**, then **Yes** | Shows a "Logged Out" page with a **Continue** button | Nothing yet |
| Then taps **Continue** | Navigates to the same `returnURL` | The same as a completed transaction |
| Taps the sample's **Close** button | Nothing | Closes VIP Connect and shows "VIP Connect closed" |

- **Reaching the `returnURL` means the session ended, not that money moved.** A cancelled deposit followed by **Continue** looks the same as a
  completed one.
- **Confirm the outcome on your server** before you update a balance or show a success message. Please contact your Pavilion Payments
  representative for the right way to do this for your integration.

The `returnURL` is `closevip://done` in the sample (`AppConfig.swift`). The web view catches it, so it needs no URL type in `Info.plist`. Use
a scheme of your own.

## Running the sample app

The sample creates a real session on your operator with fixed test data, so it needs your operator's values before it can run.

### What you need

- A Mac with Xcode, and an iPhone running iOS 16.4 or later. A simulator runs the sample, but has no bank apps, so it cannot test a return
  from a bank's app.
- An Apple developer account.
- From [operator setup](https://developer.vippreferred.com/Onboarding/operator-setup): your operator's **JWT Secret** and **JWT Issuer**,
  for the `cert` test environment, where operators test. This sample has been tested with operators on Finicity only.
- A test patron that exists for your operator, or the **New patron** switch (see [The test patron](#the-test-patron)).

### Steps

1. Clone this repository and open `VIPConnectWKWebView.xcodeproj` in Xcode.
2. Set your bundle ID, team and bank-return link, and publish your association file, as in [Configure your app](#configure-your-app).
3. Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and fill in `VIP_SECRET` and `VIP_ISSUER`. `VIP_ENVIRONMENT`
   is already set to `cert`. Git ignores `Config/Local.xcconfig`, so your values are never committed:

   | Setting | Value |
   |---|---|
   | `VIP_SECRET` | Your operator's JWT Secret, exactly as provided (a Base64 string) |
   | `VIP_ISSUER` | Your operator's JWT Issuer |
   | `VIP_ENVIRONMENT` | `cert` (already set). The app calls `https://<VIP_ENVIRONMENT>.api-gaming.paviliononline.io/sdk` |

   An xcconfig file treats `//` as the start of a comment. If your Secret contains `//`, write each one as `/$()/`.
4. If you are not using the built-in test patron, replace its values in `OperatorServer.swift`.
5. Choose the `VIPConnectWKWebView` scheme and your iPhone, then run the app.
6. Tap **Launch VIP Connect**, add a bank account and make a deposit.

### If it doesn't start

| What you see | Cause |
|---|---|
| "Build Environment variables not set" | `VIP_SECRET`, `VIP_ISSUER` or `VIP_ENVIRONMENT` is empty. Check `Config/Local.xcconfig`, then rebuild |
| "Operator token invalid" | The API rejected the operator token (HTTP 401 or 403). Check `VIP_SECRET`, `VIP_ISSUER` and `VIP_ENVIRONMENT` |
| "Session could not be created" | The API rejected the request for another reason. The Xcode console shows the HTTP status and the API's response. With **Existing patron**, check that the test patron exists for your operator |
| "No enrolled patron was found for that test SSN" | The account lookup found no patron for that SSN for your operator in this environment. Check the SSN, and that it was issued for this environment |
| "VIP_SECRET is not a valid Base64 string" | The Secret was mistyped, or it contains `//` and was cut short there. Write each `//` as `/$()/` |
| After approving in the bank's app, the patron stays in the bank's app | The Universal Link is not working: check the three values match your association file, and that it is served at `/.well-known/apple-app-site-association` |
| A "404 Not Found" page after the bank sign-in | `VIP_BANK_RETURN_HOST` or `VIP_BANK_RETURN_PATH` differs from the link VIP Connect was given |

### The test patron

The switch above the launch button picks the patron for the next session:

- **Existing patron** (the default): a patron who is already enrolled. The session is created with
  [`patronsession/existing`](https://developer.vippreferred.com/Resources/API%20Library/patron-session-existing).
  - Leave **Test SSN** empty to use the built-in test patron, in `ExistingPatron.builtIn` in `OperatorServer.swift`. It must exist for your
    operator; if it does not, replace its values with a patron of your own.
  - Or enter a test SSN that Pavilion gave you for a patron pre-loaded in the test environment. The sample finds that patron with an
    [account lookup](https://developer.vippreferred.com/Resources/API%20Library/account-lookup) (`IdType` `SS`) and creates the session with
    the VIP card number and date of birth it returns. The field is masked, and the SSN is never logged or saved. In your own app, run the
    lookup on your backend, never in the app.
- **New patron**: a patron VIP Preferred hasn't seen, who enrolls in the session. The sample makes a different one every time, with a new
  `patronID` and a made-up test ID number (`5555` followed by five random digits), and creates the session with
  [`patronsession/new`](https://developer.vippreferred.com/Resources/API%20Library/patron-session-new). Use it to go through enrollment and link a
  bank account from scratch. The values are in `newPatronTransactionData` in `OperatorServer.swift`. They are test values for a test environment:
  your app sends the patron's own details from your backend.

Each function sets a 10.00 deposit, a new
`transactionID` for every session, `productType` `0` and the `returnURL`.

## What was tested

Pavilion ran this sample on an iPhone against the `cert` test environment on 2026-12-16, with Finicity's OAuth test bank. VIP Connect
opened in the `WKWebView`, the bank's sign-in window opened and closed, and the flow ran with no errors.

Not tested in this sample:

- **Plaid.** Use the [`ASWebAuthenticationSession` sample](https://github.com/PavilionPay/VIP-Connect-iOS-Example) if your operator is on Plaid.
- **Returning from a bank's own app** through the bank-return link.
- **Withdrawals**, and any real (non-test) bank. Test your patrons' main banks before you ship.

## Building your own app

The sample is a starting point for the web view code, not for the session-creation code.

While this sample app creates its JWT token locally and accesses VIP Connect APIs directly, this is NOT a recommended practice for production apps!
Your app should not have access to your operator secrets, and should use a more secure method of obtaining a session id such as getting it from a backend
service that holds the secret values and acts as a middle layer between the app and VIP Connect's APIs.

Before you ship:

- **Move token signing and session creation to your backend.** It holds the operator secret, calls `patronsession/existing` or `patronsession/new`, and returns only the
  session id to the app.
- **Send real patron and transaction data** in place of the built-in patron and the fixed 10.00 amount.
- **Use your own `returnURL` scheme and bank-return link.**
- **Test your patrons' main banks**, with and without each bank's app installed.
- **Point at your production environment** once your operator is set up there.

What you can copy as-is: `VIPConnectWebView.swift`, and the `onOpenURL` handler in `VIPConnectWKWebViewApp.swift`.
