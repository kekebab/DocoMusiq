import Foundation

extension TimeInterval {
    /// Durée d'un morceau au format « 3:07 ».
    var trackTime: String {
        Duration.seconds(Swift.max(self, 0)).formatted(.time(pattern: .minuteSecond))
    }
}
