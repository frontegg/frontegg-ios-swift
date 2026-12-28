//
//  HostedLoginSheetWorkaround.swift
//  FronteggSwift
//

import UIKit

enum HostedLoginSheetWorkaround {

    static let firstAffectedPadOSMajorVersion = 27

    static func resolvedEmbeddedMode(
        configuredEmbeddedMode: Bool,
        isPad: Bool = UIDevice.current.userInterfaceIdiom == .pad,
        isRunningOnMac: Bool = ProcessInfo.processInfo.isiOSAppOnMac || ProcessInfo.processInfo.isMacCatalystApp,
        osMajorVersion: Int = ProcessInfo.processInfo.operatingSystemVersion.majorVersion
    ) -> Bool {
        if configuredEmbeddedMode {
            return true
        }
        let isAffectedPad = isPad && !isRunningOnMac
        return isAffectedPad && osMajorVersion >= firstAffectedPadOSMajorVersion
    }
}
