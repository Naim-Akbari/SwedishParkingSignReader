import XCTest

// The `@testable` import allows us to access `internal` classes and methods
// from our main app module, which is crucial for testing.
@testable import SwedishParkingSignReader

/// This test case is focused solely on the `SwedishSignInterpretationService`.
/// Its purpose is to verify that given a specific input string, the parsing and
/// validation logic produces the correct, expected output.
class InterpretationServiceTests: XCTestCase {
    
    // The "System Under Test" (SUT). We declare it here so it's available in all test methods.
    private var service: InterpretationServiceProtocol!

    /// This method is called before each test function in this class is run.
    /// It's the perfect place to set up a clean state for each test.
    override func setUp() {
        super.setUp()
        // For this test case, we want to test the *real* implementation.
        service = SwedishSignInterpretationService()
    }

    /// This method is called after each test function in this class has run.
    /// It's used to tear down any objects created during the test to prevent side effects.
    override func tearDown() {
        service = nil
        super.tearDown()
    }
    
    // MARK: - Parsing Tests
    
    func test_parsing_feeAndMaxTime() {
        // GIVEN: A string representing a sign with a fee and a 2-hour time limit.
        let text = "Avgift\nMax P-tid 2 tim"
        
        // WHEN: We ask the service to parse this text.
        let rule = service.parse(text: text)
        
        // THEN: The resulting `ParsedParkingRule` should have the correct properties.
        XCTAssertTrue(rule.feeRequired, "The 'feeRequired' flag should be true.")
        XCTAssertEqual(rule.timeLimitMinutes, 120, "The time limit should be converted to 120 minutes.")
    }

    func test_parsing_standardWeekdayRestriction() {
        // GIVEN: A string representing a standard weekday rule from 8 AM to 5 PM.
        let text = "8-17 Mån-Fre"
        
        // WHEN: The service parses the text.
        let rule = service.parse(text: text)
        
        // THEN: The parsed rule should contain exactly one time restriction with the correct values.
        XCTAssertEqual(rule.restrictions.count, 1, "There should be exactly one restriction parsed.")
        XCTAssertEqual(rule.restrictions.first?.applicableDays, 2...6, "Applicable days should be Monday (2) to Friday (6).")
        XCTAssertEqual(rule.restrictions.first?.startTime, 8, "Start time should be 8.")
        XCTAssertEqual(rule.restrictions.first?.endTime, 17, "End time should be 17.")
    }
    
    // MARK: - Validation Tests
    
    func test_validation_ruleIsActive() {
        // GIVEN: A rule for weekdays 8 AM to 5 PM and a specific time zone.
        let rule = service.parse(text: "8-17 Mån-Fre")
        let timeZone = TimeZone(identifier: "Europe/Stockholm")!
        // We create a specific date: a Tuesday at 10:00 AM in Stockholm.
        let date = Calendar.current.date(from: .init(timeZone: timeZone, year: 2025, month: 8, day: 12, hour: 10))!
        
        // WHEN: We validate the rule at that specific moment.
        let result = service.validate(rule: rule, at: date, in: timeZone)
        
        // THEN: The parking status should be `notAllowed` because the rule is active.
        XCTAssertEqual(result.status, .notAllowed)
    }
    
    func test_validation_ruleIsInactive_dueToWrongDay() {
        // GIVEN: A rule for weekdays 8-17.
        let rule = service.parse(text: "8-17 Mån-Fre")
        let timeZone = TimeZone(identifier: "Europe/Stockholm")!
        // We create a date that is a Saturday, outside the rule's day range.
        let date = Calendar.current.date(from: .init(timeZone: timeZone, year: 2025, month: 8, day: 16, hour: 10))!
        
        // WHEN: We validate the rule.
        let result = service.validate(rule: rule, at: date, in: timeZone)
        
        // THEN: The status should be `allowed` because the rule does not apply on Saturdays.
        XCTAssertEqual(result.status, .allowed)
    }
    
    func test_validation_ruleIsInactive_dueToWrongTime() {
        // GIVEN: A rule for weekdays 8-17.
        let rule = service.parse(text: "8-17 Mån-Fre")
        let timeZone = TimeZone(identifier: "Europe/Stockholm")!
        // We create a date that is a Tuesday, but at 6 PM (18:00), which is after the rule ends.
        let date = Calendar.current.date(from: .init(timeZone: timeZone, year: 2025, month: 8, day: 12, hour: 18))!
        
        // WHEN: We validate the rule.
        let result = service.validate(rule: rule, at: date, in: timeZone)
        
        // THEN: The status should be `allowed` because the time is outside the restricted hours.
        XCTAssertEqual(result.status, .allowed)
    }
}
