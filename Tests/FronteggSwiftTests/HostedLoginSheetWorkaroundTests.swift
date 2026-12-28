//
//  HostedLoginSheetWorkaroundTests.swift
//  FronteggSwiftTests
//

import XCTest
@testable import FronteggSwift

final class HostedLoginSheetWorkaroundTests: XCTestCase {

    func test_hostedMode_onPadWithPadOS27_usesEmbeddedWebView() {
        let embeddedMode = HostedLoginSheetWorkaround.resolvedEmbeddedMode(
            configuredEmbeddedMode: false,
            isPad: true,
            isRunningOnMac: false,
            osMajorVersion: 27
        )
        XCTAssertTrue(embeddedMode)
    }

    func test_hostedMode_onPadWithLaterPadOS_usesEmbeddedWebView() {
        let embeddedMode = HostedLoginSheetWorkaround.resolvedEmbeddedMode(
            configuredEmbeddedMode: false,
            isPad: true,
            isRunningOnMac: false,
            osMajorVersion: 28
        )
        XCTAssertTrue(embeddedMode)
    }

    func test_hostedMode_onPadWithPadOS26_keepsSystemSheet() {
        let embeddedMode = HostedLoginSheetWorkaround.resolvedEmbeddedMode(
            configuredEmbeddedMode: false,
            isPad: true,
            isRunningOnMac: false,
            osMajorVersion: 26
        )
        XCTAssertFalse(embeddedMode)
    }

    func test_hostedMode_onPhoneWithiOS27_keepsSystemSheet() {
        let embeddedMode = HostedLoginSheetWorkaround.resolvedEmbeddedMode(
            configuredEmbeddedMode: false,
            isPad: false,
            isRunningOnMac: false,
            osMajorVersion: 27
        )
        XCTAssertFalse(embeddedMode)
    }

    func test_hostedMode_padAppRunningOnMac_keepsSystemSheet() {
        let embeddedMode = HostedLoginSheetWorkaround.resolvedEmbeddedMode(
            configuredEmbeddedMode: false,
            isPad: true,
            isRunningOnMac: true,
            osMajorVersion: 27
        )
        XCTAssertFalse(embeddedMode)
    }

    func test_embeddedMode_staysEmbeddedEverywhere() {
        let embeddedMode = HostedLoginSheetWorkaround.resolvedEmbeddedMode(
            configuredEmbeddedMode: true,
            isPad: false,
            isRunningOnMac: false,
            osMajorVersion: 26
        )
        XCTAssertTrue(embeddedMode)
    }
}
