//
//  ParkingModels.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-12.
//

import Foundation
import SwiftUI // Import SwiftUI to use LocalizedStringKey

// MARK: - ParsedParkingRule
/// A pure data structure representing the parsed rules from a parking sign.
/// Conforms to `Equatable` for easy testing and state comparison.
struct ParsedParkingRule: Equatable {
    var feeRequired: Bool = false
    var timeLimitMinutes: Int?
    var restrictions: [TimeRestriction] = []

    struct TimeRestriction: Equatable {
        let applicableDays: ClosedRange<Int> // 1=Sun, 2=Mon...7=Sat
        let startTime: Int // Hour (0-23)
        let endTime: Int   // Hour (0-23)
    }
}

// MARK: - ParkingResult
/// Represents the final, user-facing result after evaluating parking rules.
/// Conforms to `Equatable` for use in `ViewState`.
struct ParkingResult: Equatable {
    enum Status { case allowed, notAllowed, conditional }
    
    let status: Status
    // message is now a String that contains the localization KEY
    let message: String
    let detailedReasoning: String
    let parsedRule: ParsedParkingRule

    // A convenience property to access the localized message as a SwiftUI Text
    var localizedMessage: Text {
        Text(LocalizedStringKey(message))
    }

    var staticDescription: String {
        var components: [String] = []
        if let limit = parsedRule.timeLimitMinutes {
            let hours = limit / 60
            components.append("Maximum parking time is \(hours) hour\(hours == 1 ? "" : "s").")
        }
        if parsedRule.feeRequired { components.append("A fee is required.") }

        if !parsedRule.restrictions.isEmpty {
            let restrictionStrings = parsedRule.restrictions.map {
                "From \($0.startTime):00 to \($0.endTime):00 on \(dayRangeToString($0.applicableDays))."
            }
            components.append("Restrictions apply: \(restrictionStrings.joined(separator: " "))")
        }

        if components.isEmpty {
            return "No specific restrictions were identified. Please double-check the sign."
        }
        return components.joined(separator: "\n")
    }

    private func dayRangeToString(_ range: ClosedRange<Int>) -> String {
        switch range {
        case 1...7: return "all days"
        case 2...6: return "Weekdays (Mon-Fri)"
        case 2...7: return "Weekdays & Saturdays (Mon-Sat)"
        case 7...7: return "Saturdays"
        case 1...1: return "Sundays"
        default: return "specific days"
        }
    }
}
