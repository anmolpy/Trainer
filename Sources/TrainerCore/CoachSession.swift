import Foundation

/// Stored in Keychain by the iOS app, never in workout backups or preferences.
public struct CoachSession: Codable, Equatable, Sendable {
    public let accessToken: String
    public let refreshToken: String
    public let expiresAt: Date
    public let projectURL: String
    public let apiURL: String

    public func needsRefresh(at now: Date = .now) -> Bool {
        expiresAt <= now.addingTimeInterval(60)
    }
    public func matches(projectURL: String, apiURL: String) -> Bool {
        self.projectURL == projectURL && self.apiURL == apiURL
    }
    public static func decodeAuthResponse(_ bytes: Data, projectURL: String, apiURL: String, at now: Date = .now) throws -> CoachSession {
        struct Response: Decodable {
            let access_token: String
            let refresh_token: String
            let expires_at: Double?
            let expires_in: Double?
        }
        let response = try JSONDecoder().decode(Response.self, from: bytes)
        guard !response.access_token.isEmpty, !response.refresh_token.isEmpty else {
            throw DataError.invalid("The sign-in service returned an incomplete session.")
        }
        let expiry = response.expires_at ?? response.expires_in.map { now.timeIntervalSince1970 + $0 }
        guard let expiry, expiry.isFinite, expiry > now.timeIntervalSince1970 else {
            throw DataError.invalid("The sign-in service returned an expired session.")
        }
        return CoachSession(accessToken: response.access_token, refreshToken: response.refresh_token, expiresAt: Date(timeIntervalSince1970: expiry), projectURL: projectURL, apiURL: apiURL)
    }
}
