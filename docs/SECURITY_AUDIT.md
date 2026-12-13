
# FocusNFlow — Security Audit

## Project Information

- Application: FocusNFlow — Campus Study Organizer
- Developer: Isaac Owusu
- Course: CSC 6360 — Mobile App Development
- Semester: Fall 2026
- Audit Date: December 13, 2026
- Firebase Project: focusnflow-ccb7a
- Development Milestone: Commit 17

## 1. Introduction

This security audit evaluates the authentication,
authorization, credential management, database access,
resource sharing, notification delivery, and privacy
mechanisms implemented in FocusNFlow.

The objective is to identify unauthorized access risks
and verify that protected academic information is
accessible only to appropriately authorized users.

## 2. Repository Security

The repository was reviewed for:

- Tracked environment credentials.
- Firebase service account private keys.
- Private application signing keys.
- Embedded privileged credentials.
- Sensitive files in Git history.
- Gitignore protection.
- Backend dependency vulnerabilities.
- Flutter dependency versions.
- Firestore security configuration.
- Cloud Storage security configuration.

No unresolved credential or dependency security issues
were identified during the performed checks.

Firebase client configuration files are distinguished
from privileged service account credentials.

Client configuration values do not replace backend
authentication and authorization.

## 3. Authentication

Firebase Authentication provides:

- Email and password registration.
- Email and password sign-in.
- Google Sign-In.
- Password reset.
- Authentication state monitoring.
- Account-specific application sessions.
- Authentication-aware navigation.

Protected application screens require an authenticated
user session.

The application also manages notification registration
during authentication and logout.

## 4. Authorization Model

FocusNFlow uses account ownership and study group
membership to determine access permissions.

The authorization model includes:

- Account owners.
- Study group owners.
- Study group members.
- Shared timer controllers.
- Resource uploaders.
- Notification recipients.

A separate global administrator role is not implemented.

Firebase security rules remain the primary enforcement
mechanism for protected database and storage operations.

## 5. Firestore Security

Firestore security rules restrict access to protected
academic information.

Protected resources include:

- User profiles.
- Academic assignments.
- Saved study plans.
- Notifications.
- Device registrations.
- Group messages.
- Study sessions.
- Shared focus timers.
- Study resource metadata.

Account-specific records are restricted according to
ownership.

Collaborative records are restricted according to group
membership and operation-specific permissions.

Campus study room writes are restricted.

Unknown collection access is denied by default.

## 6. Cloud Storage Security

Cloud Storage authorization is connected to study group
membership and resource ownership.

Resource sharing supports:

- Authenticated resource access.
- Group membership verification.
- Maximum file size validation of 10 MB.
- Supported content type restrictions.
- Authorized resource deletion.
- Incomplete-transfer cleanup.

Supported resource formats include PDF, PNG, JPG,
JPEG, and TXT.

The application does not intentionally publish resource
download URLs in Firestore resource metadata.

File content type validation is not equivalent to
malware scanning or inspection of every uploaded file.

## 7. Backend Security

Cloud Functions process application events and generate
notifications.

Backend protection mechanisms include:

- Deterministic notification identifiers.
- Recipient eligibility verification.
- Group membership checks.
- Notification preference checks.
- Device registration validation.
- Restricted private notification payloads.
- Duplicate-processing mitigation.

Exactly-once push notification delivery is not guaranteed.

## 8. Firebase Authorization Verification

### Authentication and Account Isolation

| ID | Verification Scenario | Result |
|---|---|---|
| T1 | Unauthenticated protected reads denied | Passed |
| T2 | Unauthenticated protected writes denied | Passed |
| T3 | Unauthorized profile modification denied | Passed |
| T4 | Cross-account assignment access denied | Passed |
| T5 | Cross-account saved plan access denied | Passed |
| T6 | Cross-account notification access denied | Passed |
| T7 | Unauthorized device registration modification denied | Passed |
| T8 | Authorized account access succeeds | Passed |

### Study Group Authorization

| ID | Verification Scenario | Result |
|---|---|---|
| T9 | Authenticated group discovery succeeds | Passed |
| T10 | Non-member message reads denied | Passed |
| T11 | Non-member message creation denied | Passed |
| T12 | Message sender impersonation denied | Passed |
| T13 | Unauthorized message deletion denied | Passed |
| T14 | Non-member session access denied | Passed |
| T15 | Unauthorized session revision or cancellation denied | Passed |
| T16 | Non-member shared timer access denied | Passed |
| T17 | Unauthorized timer control denied | Passed |
| T18 | Removed member protected access denied | Passed |

### Cloud Storage Authorization

| ID | Verification Scenario | Result |
|---|---|---|
| T19 | Unauthenticated downloads denied | Passed |
| T20 | Non-member downloads denied | Passed |
| T21 | Non-member uploads denied | Passed |
| T22 | Oversized uploads denied | Passed |
| T23 | Unsupported content types denied | Passed |
| T24 | Unauthorized resource deletion denied | Passed |
| T25 | Authorized uploads and downloads succeed | Passed |

### Backend and Database Protection

| ID | Verification Scenario | Result |
|---|---|---|
| T26 | Unauthorized room writes denied | Passed |
| T27 | Unknown Firestore collection access denied | Passed |
| T28 | Unknown Storage path access denied | Passed |
| T29 | Notification recipient restrictions enforced | Passed |
| T30 | Notification preferences and membership respected | Passed |

All 30 authorization verification scenarios passed.

These scenarios summarize the performed verification
and existing security coverage. They are not counted
as 30 additional automated tests.

## 9. Privacy Protection

FocusNFlow handles academic information, including
assignment details, study availability, group membership,
messages, and resource metadata.

Privacy-conscious design decisions include:

- Account-specific academic records.
- Membership-restricted collaborative information.
- Limited notification payloads.
- Restricted custom Analytics parameters.
- Sanitized custom non-fatal Crashlytics messages.
- Local scheduling and optimization algorithms.
- Synthetic research evaluation data.

The scheduling algorithms do not require academic
information to be submitted to an external generative
AI service.

## 10. Remote Config Security

Remote Config controls feature availability and
application behavior.

Remote Config feature gates are not authorization
mechanisms.

Firestore and Storage security rules remain responsible
for protecting backend information regardless of
whether a feature is enabled or disabled.

## 11. Known Security Limitations

The following limitations remain:

- Firebase App Check is not implemented.
- A separate global administrator role is not implemented.
- Cross-group scheduling conflict checks are not fully atomic.
- Authenticated group discovery exposes selected membership
  information.
- Push notification delivery is not guaranteed exactly once.
- Resource content type validation does not provide malware
  scanning.
- Automatically collected diagnostics and global fatal
  error reports are not covered by the same sanitization
  mechanism as custom non-fatal reports.
- Comprehensive penetration testing has not been performed.

The audit does not establish that the application is
completely secure or independently certified.

## 12. Audit Summary

| Verification Category | Passed |
|---|---:|
| Repository and dependency security checks | 12 |
| Firebase authorization scenarios | 30 |
| Total | 42 |

## 13. Conclusion

FocusNFlow implements authentication, ownership-based
authorization, group membership restrictions, backend
recipient validation, and privacy-conscious application
monitoring.

The performed security checks passed, and the identified
limitations are documented for future improvement.

Audit Status: PASSED WITH DOCUMENTED LIMITATIONS
