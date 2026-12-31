//
//  UserFromJWTTests.swift
//  FronteggSwiftTests
//
//  Tests for User.fromJWT() — building a minimal User from JWT access token claims.

import XCTest
@testable import FronteggSwift

final class UserFromJWTTests: XCTestCase {

    // MARK: - Test Data

    /// Synthetic claims with the same shape as a Frontegg access token.
    private func makeValidClaims() -> [String: Any] {
        return [
            "sub": "11111111-1111-4111-8111-111111111111",
            "name": "Test User",
            "email": "test.user@example.com",
            "email_verified": true,
            "metadata": ["name": "Test User", "jobTitle": "Mr"],
            "roles": ["Admin"],
            "permissions": ["fe.subscriptions.*", "fe.secure.*", "fe.connectivity.*"],
            "tenantId": "22222222-2222-4222-8222-222222222222",
            "tenantIds": [
                "33333333-3333-4333-8333-333333333333",
                "22222222-2222-4222-8222-222222222222"
            ],
            "profilePictureUrl": "https://example.com/profile/pic.jpeg",
            "externalId": NSNull(),
            "phoneNumber": NSNull(),
            "type": "userToken",
            "aud": "test-client-id",
            "iss": "https://test.example.com",
            "iat": 1774459806,
            "exp": 1774459866
        ]
    }

    // MARK: - Valid Payload

    func test_fromJWT_validPayload_returnsUser() {
        let claims = makeValidClaims()
        let user = User.fromJWT(claims)

        XCTAssertNotNil(user)
        XCTAssertEqual(user?.id, "11111111-1111-4111-8111-111111111111")
        XCTAssertEqual(user?.name, "Test User")
        XCTAssertEqual(user?.email, "test.user@example.com")
        XCTAssertEqual(user?.tenantId, "22222222-2222-4222-8222-222222222222")
        XCTAssertEqual(user?.verified, true)
        XCTAssertEqual(user?.profilePictureUrl, "https://example.com/profile/pic.jpeg")
    }

    func test_fromJWT_validPayload_buildsSyntheticTenants() {
        let claims = makeValidClaims()
        let user = User.fromJWT(claims)!

        XCTAssertEqual(user.tenants.count, 2)
        XCTAssertEqual(user.tenantIds.count, 2)
        XCTAssertEqual(user.activeTenant.id, "22222222-2222-4222-8222-222222222222")
        XCTAssertEqual(user.tenants[0].id, "33333333-3333-4333-8333-333333333333")
        XCTAssertEqual(user.tenants[1].id, "22222222-2222-4222-8222-222222222222")
    }

    func test_fromJWT_validPayload_buildsSyntheticRoles() {
        let claims = makeValidClaims()
        let user = User.fromJWT(claims)!

        XCTAssertEqual(user.roles.count, 1)
        XCTAssertEqual(user.roles[0].key, "Admin")
        XCTAssertEqual(user.roles[0].name, "Admin")
    }

    func test_fromJWT_validPayload_buildsSyntheticPermissions() {
        let claims = makeValidClaims()
        let user = User.fromJWT(claims)!

        XCTAssertEqual(user.permissions.count, 3)
        XCTAssertEqual(user.permissions[0].key, "fe.subscriptions.*")
        XCTAssertEqual(user.permissions[1].key, "fe.secure.*")
        XCTAssertEqual(user.permissions[2].key, "fe.connectivity.*")
    }

    // MARK: - Missing Required Fields

    func test_fromJWT_missingSub_returnsNil() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "sub")

        XCTAssertNil(User.fromJWT(claims))
    }

    func test_fromJWT_missingName_fallsBackToEmail() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "name")

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.name, "test.user@example.com")
    }

    func test_fromJWT_missingEmail_fallsBackToPreferredUsername() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "email")
        claims["preferred_username"] = "preferred@example.com"

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.email, "preferred@example.com")
        XCTAssertEqual(user?.name, "Test User")
    }

    func test_fromJWT_missingTenantId_fallsBackToTenantIds() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "tenantId")

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.tenantId, "33333333-3333-4333-8333-333333333333")
    }

    // MARK: - Optional Fields

    func test_fromJWT_noRoles_returnsUserWithEmptyRoles() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "roles")

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.roles.count, 0)
    }

    func test_fromJWT_noPermissions_returnsUserWithEmptyPermissions() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "permissions")

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.permissions.count, 0)
    }

    func test_fromJWT_noTenantIds_defaultsToSingleTenant() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "tenantIds")

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.tenants.count, 1)
        XCTAssertEqual(user?.tenants[0].id, "22222222-2222-4222-8222-222222222222")
    }

    func test_fromJWT_noProfilePicture_defaultsToEmpty() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "profilePictureUrl")

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.profilePictureUrl, "")
    }

    func test_fromJWT_emailVerifiedFalse() {
        var claims = makeValidClaims()
        claims["email_verified"] = false

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.verified, false)
    }

    func test_fromJWT_noEmailVerified_defaultsToFalse() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "email_verified")

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.verified, false)
    }

    func test_fromJWT_usesAlternateTenantAndProfileClaims() {
        var claims = makeValidClaims()
        claims.removeValue(forKey: "tenantId")
        claims["tenant_id"] = "tenant-alt"
        claims.removeValue(forKey: "profilePictureUrl")
        claims["picture"] = "https://example.com/picture.png"

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user)
        XCTAssertEqual(user?.tenantId, "tenant-alt")
        XCTAssertEqual(user?.profilePictureUrl, "https://example.com/picture.png")
    }

    func test_fromJWT_stringifiesMetadataObjects() {
        let user = User.fromJWT(makeValidClaims())

        XCTAssertNotNil(user?.metadata)
        XCTAssertTrue(user?.metadata?.contains("\"jobTitle\":\"Mr\"") == true)
    }

    // MARK: - JWT Decode Round-Trip

    func test_fromJWT_decodedJWT_roundTrip() throws {
        let jwt = try TestDataFactory.makeJWT(payloadDict: makeValidClaims())
        let claims = try JWTHelper.decode(jwtToken: jwt)

        let user = User.fromJWT(claims)
        XCTAssertNotNil(user, "User.fromJWT should succeed with decoded JWT claims")
        XCTAssertEqual(user?.id, "11111111-1111-4111-8111-111111111111")
        XCTAssertEqual(user?.name, "Test User")
        XCTAssertEqual(user?.email, "test.user@example.com")
        XCTAssertEqual(user?.tenantId, "22222222-2222-4222-8222-222222222222")
        XCTAssertEqual(user?.tenantIds.count, 2)
        XCTAssertEqual(user?.tenants.count, 2)
        XCTAssertEqual(user?.roles.count, 1)
        XCTAssertEqual(user?.roles.first?.key, "Admin")
        XCTAssertEqual(user?.permissions.count, 3)
        XCTAssertEqual(user?.verified, true)
    }
}
