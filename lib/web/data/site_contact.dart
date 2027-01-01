// lib/web/data/site_contact.dart
// The public support address shown on the website (Contact Us, Privacy
// Policy, Terms, Help). One place, so it is changed in one line.
//
// Empty means "not set yet": the pages then point to the Contact Us section
// and the contact form explains that email is not available, instead of
// pretending to send.

const String kSupportEmail = 'askwebsolutionss@gmail.com';

/// Date the Privacy Policy and Terms were last changed (shown on the pages).
const String kLegalLastUpdated = '28 December 2026';

bool get hasSupportEmail => kSupportEmail.trim().isNotEmpty;
