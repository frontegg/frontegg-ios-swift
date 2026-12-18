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
        isiOSAppOnMac: Bool = ProcessInfo.processInfo.isiOSAppOnMac,
        osMajorVersion: Int = ProcessInfo.processInfo.operatingSystemVersion.majorVersion
    ) -> Bool {
        if configuredEmbeddedMode {
            return true
        }
        let isAffectedPad = isPad && !isiOSAppOnMac
        return isAffectedPad && osMajorVersion >= firstAffectedPadOSMajorVersion
    }
}
