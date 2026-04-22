//
//  MoviesAppApp.swift
//  MoviesApp
//
//  Created by omkar.a.deshmukh on 17/04/26.
//

import FirebaseCore
import SwiftUI

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication
            .LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        FirebaseApp.configure()
        return true
    }
}

@main
struct MoviesAppApp: App {
    init() {
        @UIApplicationDelegateAdaptor(AppDelegate.self) var delegat

        FirebaseConfiguration.shared.setLoggerLevel(.debug)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
