//
//  EmbeddedLoginRootViewControllerTests.swift
//  FronteggSwiftTests
//
//  Regression coverage for FR-25926: embeddedLogin must never terminate the
//  host app (exit) when no root view controller is available. It should
//  surface `.couldNotFindRootViewController` through the completion handler.
//

import XCTest
import SwiftUI
@testable import FronteggSwift

private final class PresentingRootViewController: UIViewController {
    var stubPresented: UIViewController?
    override var presentedViewController: UIViewController? { stubPresented }
}

private final class PresentedEmbeddedLoginController: UIHostingController<EmbeddedLoginModal> {
    var stubPresenting: UIViewController?
    override var presentingViewController: UIViewController? { stubPresenting }
}

private final class RecordingRootViewController: UIViewController {
    var onPresent: ((Bool) -> Void)?
    override func present(_ viewControllerToPresent: UIViewController, animated flag: Bool, completion: (() -> Void)? = nil) {
        onPresent?(Thread.isMainThread)
    }
}

final class EmbeddedLoginRootViewControllerTests: XCTestCase {

    private var auth: FronteggAuth!
    private var credentialManager: CredentialManager!

    override func setUp() {
        super.setUp()
        NetworkStatusMonitor._testReset()
        credentialManager = CredentialManager(serviceKey: "frontegg-embedded-rootvc-tests-\(UUID().uuidString)")
        auth = FronteggAuth(
            baseUrl: "https://test.example.com",
            clientId: "test-client-id",
            applicationId: nil,
            credentialManager: credentialManager,
            isRegional: false,
            regionData: [],
            embeddedMode: true,
            isLateInit: true,
            entitlementsEnabled: false
        )
        auth.setIsLoading(false)
        auth.setInitializing(false)
        auth.setShowLoader(false)
    }

    override func tearDown() {
        auth?.testRootViewControllerOverride = nil
        auth?.loginCompletion = nil
        auth?.cancelScheduledTokenRefresh()
        auth = nil
        Thread.sleep(forTimeInterval: 0.1)
        NetworkStatusMonitor._testReset()
        credentialManager?.clear()
        credentialManager = nil
        super.tearDown()
    }

    func testEmbeddedLoginWithoutRootViewControllerReportsErrorViaCompletion() {
        // The headless SPM test host has no window / root view controller, so
        // getRootVC() returns nil — the exact condition that triggered exit(500).
        guard auth.getRootVC() == nil else {
            return XCTFail("Test host unexpectedly has a root view controller; cannot exercise the no-rootVC path")
        }

        let completed = expectation(description: "embeddedLogin completion is invoked")
        var receivedError: FronteggError?

        auth.embeddedLogin({ result in
            if case .failure(let error) = result {
                receivedError = error
            }
            completed.fulfill()
        }, loginHint: nil)

        wait(for: [completed], timeout: 2.0)

        guard case .authError(.couldNotFindRootViewController) = receivedError else {
            return XCTFail("Expected .couldNotFindRootViewController, got \(String(describing: receivedError))")
        }
    }

    private func presentEmbeddedModalWithInFlightLogin() -> () -> Int {
        let root = PresentingRootViewController()
        root.stubPresented = UIHostingController(rootView: EmbeddedLoginModal(parentVC: nil))
        auth.testRootViewControllerOverride = root
        var firstCallerCompletions = 0
        auth.loginCompletion = { _ in firstCallerCompletions += 1 }
        return { firstCallerCompletions }
    }

    func testEmbeddedLoginWhileModalPresentedCompletesSecondCallerWithOperationCanceled() {
        let firstCallerCompletions = presentEmbeddedModalWithInFlightLogin()

        let completed = expectation(description: "second embeddedLogin completion is invoked")
        var receivedError: FronteggError?
        var completedOnMainThread = false

        auth.embeddedLogin({ result in
            completedOnMainThread = Thread.isMainThread
            if case .failure(let error) = result {
                receivedError = error
            }
            completed.fulfill()
        }, loginHint: nil)

        wait(for: [completed], timeout: 2.0)

        guard case .authError(.operationCanceled) = receivedError else {
            return XCTFail("Expected .operationCanceled, got \(String(describing: receivedError))")
        }
        XCTAssertEqual(receivedError?.category, .cancelled)
        XCTAssertTrue(completedOnMainThread)
        XCTAssertNotNil(auth.loginCompletion, "In-flight login completion must be preserved")
        XCTAssertEqual(firstCallerCompletions(), 0)
    }

    func testLoginAsyncWhileEmbeddedModalPresentedThrowsInsteadOfHanging() {
        let firstCallerCompletions = presentEmbeddedModalWithInFlightLogin()

        let finished = expectation(description: "loginAsync returns")
        var thrown: Error?
        let auth = self.auth!
        Task {
            do {
                _ = try await auth.loginAsync()
            } catch {
                thrown = error
            }
            finished.fulfill()
        }

        wait(for: [finished], timeout: 2.0)

        guard case .authError(.operationCanceled)? = thrown as? FronteggError else {
            return XCTFail("Expected .operationCanceled, got \(String(describing: thrown))")
        }
        XCTAssertEqual(firstCallerCompletions(), 0)
    }

    func testLoginRetriedFromInsideCompletionKeepsTheNewLoginCompletion() {
        auth.testRootViewControllerOverride = RecordingRootViewController()
        var firstCallerCompletions = 0
        var retryCompletions = 0

        auth.embeddedLogin({ _ in
            firstCallerCompletions += 1
            self.auth.embeddedLogin({ _ in retryCompletions += 1 }, loginHint: nil)
        }, loginHint: nil)

        auth.loginCompletion?(.failure(.authError(.operationCanceled)))

        XCTAssertEqual(firstCallerCompletions, 1, "the first caller must be completed exactly once")
        XCTAssertNotNil(auth.loginCompletion, "a login retried from the completion must keep its own completion")

        auth.loginCompletion?(.failure(.authError(.operationCanceled)))
        XCTAssertEqual(retryCompletions, 1)
        XCTAssertEqual(firstCallerCompletions, 1)
    }

    func testEmbeddedLoginPresentsFromTheSheetTheAppAlreadyShows() {
        let root = PresentingRootViewController()
        let appSheet = RecordingRootViewController()
        root.stubPresented = appSheet
        auth.testRootViewControllerOverride = root
        var presentedFromSheet = false
        appSheet.onPresent = { _ in presentedFromSheet = true }

        auth.embeddedLogin(nil, loginHint: nil)

        XCTAssertTrue(presentedFromSheet, "embedded login must be presented from the topmost presented screen")
    }

    func testMagicLinkPresentsLoginFromTheSheetTheAppAlreadyShows() {
        PlistHelper.testConfigOverride = FronteggPlist(
            lateInit: true,
            payload: .singleRegion(.init(baseUrl: "https://test.example.com", clientId: "test-client-id")),
            keepUserLoggedInAfterReinstall: false
        )
        defer { PlistHelper.testConfigOverride = nil }

        let root = PresentingRootViewController()
        let appSheet = RecordingRootViewController()
        root.stubPresented = appSheet
        auth.testRootViewControllerOverride = root
        var presentedFromSheet = false
        appSheet.onPresent = { _ in presentedFromSheet = true }

        let magicLink = URL(string: "https://test.example.com/oauth/account/login/magic-link?token=test-token")!
        XCTAssertTrue(auth.handleOpenUrl(magicLink))

        XCTAssertTrue(presentedFromSheet, "a magic link must open the login from the topmost presented screen")
    }

    func testEmbeddedLoginPresenterStopsAtAnEmbeddedLoginAlreadyOnScreen() {
        let root = PresentingRootViewController()
        root.stubPresented = UIHostingController(rootView: EmbeddedLoginModal(parentVC: nil))

        XCTAssertIdentical(auth.embeddedLoginPresenter(from: root), root)
    }

    func testEmbeddedLoginPresenterStartingAtTheLoginOnScreenReturnsTheScreenThatPresentedIt() {
        let appRoot = PresentingRootViewController()
        let loginOnScreen = PresentedEmbeddedLoginController(rootView: EmbeddedLoginModal(parentVC: nil))
        appRoot.stubPresented = loginOnScreen
        loginOnScreen.stubPresenting = appRoot

        XCTAssertIdentical(auth.embeddedLoginPresenter(from: loginOnScreen), appRoot)
    }

    func testLoginAsyncFromBackgroundTaskPresentsEmbeddedLoginOnMainThread() {
        PlistHelper.testConfigOverride = FronteggPlist(
            lateInit: true,
            payload: .singleRegion(.init(baseUrl: "https://test.example.com", clientId: "test-client-id")),
            keepUserLoggedInAfterReinstall: false
        )
        defer { PlistHelper.testConfigOverride = nil }
        FronteggApp.shared.manualInit(baseUrl: "https://test.example.com", cliendId: "test-client-id")

        let root = RecordingRootViewController()
        auth.testRootViewControllerOverride = root
        let presented = expectation(description: "embedded login presented")
        var presentedOnMainThread = false
        root.onPresent = { onMain in
            presentedOnMainThread = onMain
            presented.fulfill()
        }

        let finished = expectation(description: "loginAsync returns")
        let auth = self.auth!
        Task.detached {
            _ = try? await auth.loginAsync()
            finished.fulfill()
        }

        wait(for: [presented], timeout: 2.0)
        DispatchQueue.main.async {
            auth.loginCompletion?(.failure(.authError(.operationCanceled)))
        }
        wait(for: [finished], timeout: 2.0)

        XCTAssertTrue(presentedOnMainThread, "loginAsync must drive the login UI on the main thread")
    }
}
