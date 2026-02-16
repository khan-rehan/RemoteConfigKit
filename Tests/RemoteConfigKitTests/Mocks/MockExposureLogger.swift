import Foundation
@testable import RemoteConfigKit

actor MockExposureLogger: ExposureLogging {
    private var _loggedEvents: [ExposureEvent] = []

    var loggedEvents: [ExposureEvent] {
        _loggedEvents
    }

    func logExposure(_ event: ExposureEvent) async {
        _loggedEvents.append(event)
    }
}
