//
//  AppAnalystics.swift
//  MoviesApp
//
//  Created by v.ganeshrao.wagh on 20/04/26.
//

import Firebase
import FirebaseAnalytics
import FirebaseCrashlytics
import Foundation

struct AppAnalytics {
    static func screen(screen: String) {
        Analytics.logEvent("screen_view", parameters: ["screen": screen])
    }
    
    static func movieSelected(movieName: String, screen: String) {
        Analytics.logEvent(
            "movie_clicked",
            parameters: [
                "movie_name": movieName,
                "screen_name": screen,
                "timestamp": Date().description,
            ]
        )
    }
    
    static func logButtonTap(name: String, screen: String) {
        Analytics.logEvent(
            "button_tap",
            parameters: [
                "button_name": name,
                "screen_name": screen,
                "timestamp": Date().description,
            ]
        )
    }

    static func logNetworkRequest(path: String, method: String) {
        Analytics.logEvent(
            "api_request_start",
            parameters: [
                "path": path,
                "method": method,
            ]
        )
    }

    // 2. Track API Failures (The "Why" it stopped)
    static func logNetworkError(path: String, errorCode: Int, message: String) {
        Analytics.logEvent(
            "api_request_failure",
            parameters: [
                "path": path,
                "error_code": errorCode,
                "error_message": message,
            ]
        )
        // Also send to Crashlytics so you get a technical report
        Crashlytics.crashlytics().log(
            "API Error \(errorCode) on \(path): \(message)"
        )
    }

    // 3. Track Authentication (Login/Biometric)
    static func logAuthEvent(method: String, success: Bool) {
        Analytics.logEvent(
            AnalyticsEventLogin,
            parameters: [
                AnalyticsParameterMethod: method,
                "success": success ? 1 : 0,
            ]
        )
    }

    // 4. Track Validation Errors (e.g., User enters invalid IBAN)
    static func logValidationError(fieldName: String, reason: String) {
        Analytics.logEvent(
            "form_validation_error",
            parameters: [
                "field": fieldName,
                "reason": reason,
            ]
        )
    }
}
