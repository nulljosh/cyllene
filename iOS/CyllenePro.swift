import SwiftUI

extension ProPlan {
    static let app = ProPlan(
        name: "Cyllene Pro", base: "com.nulljosh.hermes.pro", firstVersion: "11.1.0", firstBuild: "202612181700",
        symbol: "chart.line.uptrend.xyaxis",
        points: [("30 days of downloads and proceeds for each app", "chart.line.uptrend.xyaxis"),
                 ("A notification when an app moves in review", "bell.badge"),
                 ("More than one App Store Connect account", "person.2")],
        alwaysFree: "Apps, status, versions, builds, TestFlight, reviews and replies stay free.",
        privacy: URL(string: "https://cyllene.jaybulb.com/privacy")!)
}
