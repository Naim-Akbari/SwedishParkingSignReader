//
//  Logging.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-12.
//

import Foundation
import os.log

/// A centralized logging structure for consistent, categorized logging throughout the app.
/// This uses Apple's unified logging system (os_log) for high performance and integration
/// with the macOS Console app.
///
/// Usage:
/// ```
/// Logger.ocr.info("Starting OCR process...")
/// Logger.interpretation.error("Failed to parse rule: \(error.localizedDescription)")
/// ```
enum Logger {
    /// It's best practice to define a subsystem using the app's bundle identifier
    /// to uniquely identify log messages in the system-wide console.
    private static let subsystem = Bundle.main.bundleIdentifier!

    /// Logs events related to the OCR and Vision process.
    static let ocr = OSLog(subsystem: subsystem, category: "OCRService")
    
    /// Logs events related to parsing text and interpreting rules.
    static let interpretation = OSLog(subsystem: subsystem, category: "InterpretationService")
    
    /// Logs events related to the user interface, view state, and ViewModels.
    static let ui = OSLog(subsystem: subsystem, category: "UI")
    
    /// Logs events related to location services.
    static let location = OSLog(subsystem: subsystem, category: "LocationService")
}

// MARK: - Convenience Methods
// This extension adds simple helper methods to OSLog, making the call sites cleaner.
// Instead of the verbose os_log call, we can just use `Logger.ui.info("message")`.
extension OSLog {
    /// Logs a message with the `info` log level.
    func info(_ message: String) {
        // The `%{public}s` format ensures the string is readable in the Console app.
        // By default, dynamic strings are redacted for privacy.
        os_log("%{public}s", log: self, type: .info, message)
    }
    
    /// Logs a message with the `debug` log level.
    func debug(_ message: String) {
        os_log("%{public}s", log: self, type: .debug, message)
    }
    
    /// Logs a message with the `error` log level.
    func error(_ message: String) {
        os_log("%{public}s", log: self, type: .error, message)
    }
}
