//
//  LocationService.swift
//  SwedishParkingSignReader
//
//  Created by Naim Akbary on 2025-08-12.
//

import Foundation
import CoreLocation
import os.log

// MARK: - Protocol
/// Defines the contract for a service that provides location-based data, such as the user's current time zone.
///
/// ARCHITECTURAL NOTE:
/// This protocol decouples the rest of the app from the specifics of `CoreLocation`.
/// This is essential for testing, as we can create a `MockLocationService` that returns
/// a fixed time zone, allowing us to test our logic for different parts of the world
/// without actually being there.
protocol LocationServiceProtocol {
    /// Asynchronously requests the current time zone based on the user's location.
    /// Falls back to the system's current time zone on failure.
    func getTimeZone() async -> TimeZone
    
    /// Requests user authorization for location services if it hasn't been requested before.
    func requestAuthorization()
}


// MARK: - Implementation

/// A concrete implementation of `LocationServiceProtocol` using Apple's `CoreLocation` framework.
///
/// This class encapsulates all the delegate-based logic of `CLLocationManager` and exposes
/// it through a clean, modern `async/await` interface.
class CLLocationService: NSObject, LocationServiceProtocol {
    
    // MARK: - Properties
    private let locationManager = CLLocationManager()
    
    // An async `continuation` to bridge the delegate callback with the async `getTimeZone` function.
    // This is the modern replacement for completion handler closures.
    private var timeZoneContinuation: CheckedContinuation<TimeZone, Never>?

    // MARK: - Initialization
    override init() {
        super.init()
        self.locationManager.delegate = self
    }

    // MARK: - Protocol Conformance
    
    /// Triggers a one-time request for the user's authorization status.
    /// This should be called when the app first appears.
    func requestAuthorization() {
        if locationManager.authorizationStatus == .notDetermined {
            Logger.location.info("Requesting 'When In Use' location authorization.")
            locationManager.requestWhenInUseAuthorization()
        }
    }

    /// Asynchronously fetches the time zone.
    /// This function will not return until the location manager delegate receives a location or fails.
    func getTimeZone() async -> TimeZone {
        Logger.location.info("Requesting single location update to determine time zone.")
        locationManager.requestLocation() // Triggers the delegate methods
        
        return await withCheckedContinuation { [weak self] continuation in
            self?.timeZoneContinuation = continuation
        }
    }
}

// MARK: - CLLocationManagerDelegate
extension CLLocationService: CLLocationManagerDelegate {
    
    /// Called when the location manager successfully receives a location update.
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else {
            Logger.location.error("Delegate received locations array, but it was empty. Falling back to system time zone.")
            resumeContinuation(with: .current)
            return
        }
        
        Logger.location.info("Successfully received location. Starting reverse geocode for time zone.")
        let geocoder = CLGeocoder()
        
        // Reverse geocode the location to get placemark details, including the time zone.
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            if let error = error {
                Logger.location.error("Reverse geocoding failed: \(error.localizedDescription). Falling back to system time zone.")
                self?.resumeContinuation(with: .current)
                return
            }
            
            if let placemark = placemarks?.first, let timeZone = placemark.timeZone {
                Logger.location.info("Successfully determined time zone: \(timeZone.identifier)")
                self?.resumeContinuation(with: timeZone)
            } else {
                Logger.location.error("Geocoding succeeded but found no placemark or time zone. Falling back to system time zone.")
                self?.resumeContinuation(with: .current)
            }
        }
    }

    /// Called when the location manager fails to get a location.
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Logger.location.error("Location manager failed with error: \(error.localizedDescription). Falling back to system time zone.")
        // In case of any failure, we safely fall back to the system's current time zone.
        resumeContinuation(with: .current)
    }
    
    /// A helper function to safely resume the async continuation and prevent memory leaks.
    private func resumeContinuation(with timeZone: TimeZone) {
        // Ensure we only resume the continuation once.
        timeZoneContinuation?.resume(returning: timeZone)
        timeZoneContinuation = nil
    }
    
    // This delegate method is required but can be left empty if we don't need to react to auth changes.
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Logger.location.info("Location authorization status changed to: \(String(describing: manager.authorizationStatus.rawValue))")
    }
}
