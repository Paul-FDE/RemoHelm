import Foundation

enum AppLinks {
    static let githubRepository = URL(string:"https://github.com/Paul-FDE/RemoHelm")!
    static func website(for locale: Locale) -> URL { githubRepository }
}
