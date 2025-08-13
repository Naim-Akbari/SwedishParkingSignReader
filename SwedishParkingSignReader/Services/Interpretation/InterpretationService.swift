//
//  InterpretationService.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-12.
//

import Foundation
import os.log

// MARK: - Protocol
protocol InterpretationServiceProtocol {
    func parse(text: String) -> ParsedParkingRule
    func validate(rule: ParsedParkingRule, at date: Date, in timeZone: TimeZone) -> ParkingResult
}


// MARK: - Implementation
class SwedishSignInterpretationService: InterpretationServiceProtocol {

    func parse(text: String) -> ParsedParkingRule {
        let cleanedText = cleanAndNormalize(text: text)
        Logger.interpretation.info("Parsing cleaned text: \(cleanedText)")
        var rule = ParsedParkingRule()

        // --- GLOBAL RULES ---
        // Check the *entire* cleaned text for these keywords.

        // 1. Check for fee requirement.
        if cleanedText.contains("avgift") {
            rule.feeRequired = true
        }
        
        // 2. Check for a maximum time limit.
        if cleanedText.contains("max p-tid") {
            // Find the first number in the line that contains "max p-tid"
            let lines = cleanedText.split(separator: "\n").map { String($0) }
            for line in lines {
                if line.contains("max p-tid") {
                    if let numberMatch = line.firstMatch(of: /\d+/) {
                        let numberString = String(numberMatch.output)
                        if let hours = Int(numberString) {
                            rule.timeLimitMinutes = hours * 60 // Correctly convert to minutes
                            break // Stop looking once found
                        }
                    }
                }
            }
        }
        
        // --- LINE-BY-LINE RESTRICTIONS ---
        // Now, iterate through the lines again to find specific time-based rules.
        let lines = cleanedText.split(separator: "\n").map { String($0) }
        for line in lines {
            if let restriction = parseTimeAndDayRule(from: line) {
                rule.restrictions.append(restriction)
            }
        }
        
        Logger.interpretation.info("Parsed rule with feeRequired: \(rule.feeRequired), timeLimit: \(String(describing: rule.timeLimitMinutes))")
        return rule
    }
    
    func validate(rule: ParsedParkingRule, at date: Date, in timeZone: TimeZone) -> ParkingResult {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let currentWeekday = calendar.component(.weekday, from: date)
            let currentHour = calendar.component(.hour, from: date)
            
            Logger.interpretation.info("Validating rule for date: \(date), weekday: \(currentWeekday), hour: \(currentHour) in \(timeZone.identifier)")
            
            for restriction in rule.restrictions {
                let days = restriction.applicableDays
                let start = restriction.startTime
                let end = restriction.endTime
                
                // Check if the current time falls within any of the restriction periods.
                if days.contains(currentWeekday) && (currentHour >= start && currentHour < end) {
                    Logger.interpretation.info("Found active restriction: \(start):00-\(end):00 on days \(days).")
                    
                    // **FIXED**: Return the localization KEY, not the localized string.
                    let messageKey = rule.feeRequired ? "result_fee_required" : "result_not_allowed"
                    return ParkingResult(status: .notAllowed, message: messageKey, detailedReasoning: "", parsedRule: rule)
                }
            }
            
            Logger.interpretation.info("No active restrictions found.")
            
            // **FIXED**: Return the localization KEY, not the localized string.
            let messageKey = "result_allowed"
            return ParkingResult(status: .allowed, message: messageKey, detailedReasoning: "", parsedRule: rule)
        }

    private func cleanAndNormalize(text: String) -> String {
        var cleaned = text.lowercased()
        
        // Normalize dashes and remove extra whitespace first
        cleaned = cleaned.replacingOccurrences(of: "–", with: "-")
        cleaned = cleaned.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        
        // **FIXED**: Make the replacements more specific. We only want to replace
        // these characters when they appear as standalone "words", which often
        // happens when OCR misreads a number in a time range.
        // We add spaces around them to ensure we don't corrupt real words.
        cleaned = cleaned.replacingOccurrences(of: " i ", with: " 1 ")
        cleaned = cleaned.replacingOccurrences(of: " s ", with: " 5 ")
        cleaned = cleaned.replacingOccurrences(of: " o ", with: " 0 ")

        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    

    private func parseTimeAndDayRule(from line: String) -> ParsedParkingRule.TimeRestriction? {
        guard let timeMatch = line.range(of: #"(\d{1,2})\s*-\s*(\d{1,2})"#, options: .regularExpression) else {
            return nil
        }
        
        let timeParts = line[timeMatch].components(separatedBy: .decimalDigits.inverted).compactMap { Int($0) }
        guard timeParts.count == 2 else { return nil }
        let (startHour, endHour) = (timeParts[0], timeParts[1])
        
        var applicableDays: ClosedRange<Int>?
        if line.contains("mån-fre") || line.contains("vardag") {
            applicableDays = 2...6
        } else if line.contains("lör") {
            applicableDays = 7...7
        } else if line.contains("sön") || line.contains("helgdag") {
            applicableDays = 1...1
        } else if line.contains("alla dagar") {
            applicableDays = 1...7
        }
        
        if let days = applicableDays {
            return .init(applicableDays: days, startTime: startHour, endTime: endHour)
        }
        
        return nil
    }
}
