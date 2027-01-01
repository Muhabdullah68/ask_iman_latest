// lib/web/pages/info_pages.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE: Privacy Policy, Terms of Service, Help & FAQ.
//
// Every statement here describes what the app and website actually do (see
// the services under lib/core and lib/features). When a data flow changes,
// change this text and kLegalLastUpdated in data/site_contact.dart.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/figma_tokens.dart';
import '../data/site_contact.dart';
import '../web_router.dart' show WebRoutes;
import '../widgets/web_widgets.dart';

/// One heading plus paragraphs and/or bullet points.
class _DocSection {
  final String heading;
  final List<String> paragraphs;
  final List<String> bullets;
  const _DocSection(
    this.heading, {
    this.paragraphs = const [],
    this.bullets = const [],
  });
}

String get _contactSentence => hasSupportEmail
    ? 'email us at $kSupportEmail'
    : 'contact us through the Contact Us section of the About page';

// ── Privacy Policy ──────────────────────────────────────────────────────────

List<_DocSection> get _privacySections => [
  const _DocSection(
    'Who we are',
    paragraphs: [
      'Ask Iman is an Islamic learning app and website: Quran, Hadith, prayer '
          'times, Qibla direction, a Hijri calendar, Islamic studies, a '
          'community area, charity campaigns and Ask Iman AI. This policy '
          'explains what information we use, why, and the choices you have.',
    ],
  ),
  const _DocSection(
    'Information you give us',
    bullets: [
      'Account details: your name, email address and the role you sign up '
          'for (for example student or teacher). Passwords are handled by '
          'Firebase Authentication; we never see or store them.',
      'Profile and progress: prayer logs, streaks and reading progress you '
          'record in the app.',
      'Community content: classes, groups, family groups, reminders and '
          'messages you create or send, and reports you file.',
      'Charity donations: the amount, an optional message and the payment '
          'screenshot you upload as proof. Screenshots are stored in Firebase '
          'Storage and used only by our team to verify and approve donations.',
      'Charity help requests: your name, father\'s name, address, contact '
          'details, account details for receiving help, and photos of the '
          'front and back of your CNIC (national ID card). If your request is '
          'approved, its title, description and the account details are shown '
          'on a public campaign so donors can send help. Everything else, '
          'including the CNIC photos and your address, is used only by our '
          'team to verify the request and is never shown publicly.',
      'Messages you send us through the contact options.',
    ],
  ),
  const _DocSection(
    'Ask Iman AI',
    paragraphs: [
      'When you ask a question, the text you type is sent to our AI service '
          '(hosted on Cloudflare) to prepare an answer from the Quran and '
          'Hadith. If you choose to send a voice message or a photo, the '
          'recording or image may also be sent so it can be transcribed or '
          'read. A random device identifier is sent with each request only to '
          'apply fair-use limits. Please do not include private personal '
          'details in your questions. Conversations are kept on your device; '
          'we do not attach them to your account.',
    ],
  ),
  const _DocSection(
    'Location',
    paragraphs: [
      'Prayer times and the Qibla direction are calculated on your device '
          'from your location. The last location is saved on your device so '
          'times appear quickly next time. We do not upload your location to '
          'our servers. You can refuse location access and choose a city '
          'instead.',
    ],
  ),
  const _DocSection(
    'Notifications',
    paragraphs: [
      'If you allow notifications, the app stores a Firebase Cloud Messaging '
          'token so we can send prayer reminders and community or charity '
          'updates. You can turn notifications off in the app or in your '
          'device settings at any time.',
    ],
  ),
  const _DocSection(
    'Services we use',
    bullets: [
      'Google Firebase: sign-in, database, file storage and notifications.',
      'Cloudflare: the Ask Iman AI service.',
      'Vercel: hosting for this website.',
    ],
    paragraphs: [
      'These providers process data on our behalf under their own security '
          'and privacy terms. We do not sell your personal information and we '
          'do not use it for advertising.',
    ],
  ),
  const _DocSection(
    'How long we keep it',
    paragraphs: [
      'We keep account and community data while your account is active. '
          'Charity records may be kept longer where they are needed to show '
          'how donations were handled.',
    ],
  ),
  _DocSection(
    'Your choices and rights',
    paragraphs: [
      'You can update your profile in the app. To ask for a copy of your '
          'data, a correction, or deletion of your account and its data, '
          '$_contactSentence. We will answer within 30 days.',
    ],
  ),
  const _DocSection(
    'Children',
    paragraphs: [
      'Ask Iman is not directed at children under 13. Children may use it '
          'with a parent or guardian, who should create and manage the '
          'account.',
    ],
  ),
  const _DocSection(
    'Security',
    paragraphs: [
      'Data travels over encrypted connections (HTTPS), and access to stored '
          'data is limited by database security rules to the people who need '
          'it. No system is completely secure, so please use a strong, unique '
          'password.',
    ],
  ),
  const _DocSection(
    'Changes to this policy',
    paragraphs: [
      'If we change this policy we will update the date at the top of this '
          'page, and tell you in the app if the change is significant.',
    ],
  ),
];

// ── Terms of Service ────────────────────────────────────────────────────────

List<_DocSection> get _termsSections => [
  const _DocSection(
    'Using Ask Iman',
    paragraphs: [
      'By using the Ask Iman app or website you agree to these terms. If you '
          'do not agree, please do not use the service.',
    ],
  ),
  const _DocSection(
    'Religious guidance',
    paragraphs: [
      'Quran text, translations, tafseer and Hadith are taken from published '
          'sources named in the app. Ask Iman AI answers only from those '
          'sources and shows the references it used, but it can still be '
          'wrong or incomplete. It is not a fatwa. For rulings on your own '
          'situation, consult a qualified scholar.',
      'Prayer times are calculated with recognised methods and may differ by '
          'a few minutes from your local mosque. Hijri dates are calculated and '
          'may differ by a day from local moon sighting. Follow your local '
          'mosque or authority for the start of Ramadan and the Eids.',
    ],
  ),
  const _DocSection(
    'Your account',
    bullets: [
      'Give accurate information and keep your password private.',
      'You are responsible for activity on your account.',
      'Teacher and other special roles are approved by our team and can be '
          'withdrawn.',
    ],
  ),
  const _DocSection(
    'Community rules',
    bullets: [
      'Be respectful. No abuse, harassment, hate speech or sectarian attacks.',
      'Do not post unlawful, indecent or misleading content, or spam.',
      'Do not share other people\'s private information.',
      'We may remove content and suspend accounts that break these rules. You '
          'can report content in the app.',
    ],
  ),
  const _DocSection(
    'Charity',
    paragraphs: [
      'Ask Iman lists charity campaigns and helps record donations. Payments '
          'are made directly to the account details shown on each campaign; '
          'Ask Iman does not process card payments. Our team checks campaigns '
          'and donation proofs before approving them, but we cannot guarantee '
          'how a third party uses funds. Please give with care.',
    ],
  ),
  const _DocSection(
    'Content and copyright',
    paragraphs: [
      'The Ask Iman name, design and original content belong to Ask Iman. '
          'Quran and Hadith texts and translations belong to their respective '
          'publishers and are used as credited. You keep ownership of what you '
          'post, and allow us to display it within the service.',
    ],
  ),
  const _DocSection(
    'Availability and liability',
    paragraphs: [
      'We work to keep Ask Iman available and accurate, but the service is '
          'provided "as is". To the extent the law allows, Ask Iman is not '
          'liable for losses arising from its use.',
    ],
  ),
  _DocSection(
    'Changes and contact',
    paragraphs: [
      'We may update these terms; the date at the top shows the latest '
          'version. For questions, $_contactSentence.',
    ],
  ),
];

// ── Help & FAQ ──────────────────────────────────────────────────────────────

const List<({String q, String a})> _faqs = [
  (
    q: 'Is Ask Iman free?',
    a:
        'Yes. Reading the Quran and Hadith, prayer times, the Qibla finder, the '
        'calendar, tasbeeh and Ask Iman AI are free. Ask Iman AI has a daily '
        'fair-use limit.',
  ),
  (
    q: 'Where do the Quran text and translations come from?',
    a:
        'The Arabic text is the Hafs narration. The English translation is '
        'Sahih International and the Urdu translation is by Ahmed Ali. Each '
        'source is named where it is shown.',
  ),
  (
    q: 'How does Ask Iman AI answer questions?',
    a:
        'It first looks for the relevant ayahs and hadith in the bundled Quran '
        'and six major hadith collections, then writes a short answer that may '
        'only use those passages. The exact passages are shown as reference '
        'cards under the answer. If it cannot find a reliable source it says '
        'so instead of guessing.',
  ),
  (
    q: 'Can I ask in Urdu or Roman Urdu?',
    a:
        'Yes. Ask in English, Urdu or Roman Urdu (Urdu written in English '
        'letters); by default the answer is in the same language. You can '
        'choose a fixed answer language from the language button.',
  ),
  (
    q: 'Is an AI answer a fatwa?',
    a:
        'No. It summarises what the shown passages say. For a ruling on your own '
        'situation, please ask a qualified scholar.',
  ),
  (
    q: 'Why are my prayer times different from my mosque?',
    a:
        'Times depend on the calculation method and on the Asr rule (Hanafi or '
        'the other schools). Choose the method and school used in your area on '
        'the Prayer Times page. Small differences of a few minutes are normal.',
  ),
  (
    q: 'How is the Qibla direction found?',
    a:
        'From your location we calculate the great-circle direction to the Kaaba '
        'in Makkah, measured clockwise from true north. On a phone, the app '
        'can use the compass; on a computer, use the angle with a compass or '
        'a map.',
  ),
  (
    q: 'Why is the Hijri date one day different from my country?',
    a:
        'The calendar is calculated, which matches the Umm al-Qura calendar most '
        'of the time. Many countries start months by local moon sighting, '
        'which can be a day later. Follow your local announcement for Ramadan '
        'and the Eids.',
  ),
  (
    q: 'How do charity donations work?',
    a:
        'Each campaign shows where to send your donation. After paying, upload '
        'the payment screenshot so our team can verify it and update the '
        'campaign. Ask Iman does not take card payments itself.',
  ),
  (
    q: 'Do I need an account?',
    a:
        'No account is needed to read, use the tools or ask the AI. An account '
        'lets you join the community, save progress and record donations.',
  ),
  (
    q: 'I forgot my password.',
    a:
        'On the Sign In page choose "Forgot password" and enter your email. '
        'You will receive a link to set a new password.',
  ),
  (
    q: 'How do I delete my account or data?',
    a:
        'Contact us using the details below and we will delete your account and '
        'its data, normally within 30 days.',
  ),
];

// ── Pages ───────────────────────────────────────────────────────────────────

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});
  @override
  Widget build(BuildContext context) => _DocPage(
    eyebrow: 'Legal',
    title: 'Privacy Policy',
    intro: 'Last updated: $kLegalLastUpdated',
    sections: _privacySections,
  );
}

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});
  @override
  Widget build(BuildContext context) => _DocPage(
    eyebrow: 'Legal',
    title: 'Terms of Service',
    intro: 'Last updated: $kLegalLastUpdated',
    sections: _termsSections,
  );
}

class HelpFaqPage extends StatelessWidget {
  const HelpFaqPage({super.key});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return WebPageScaffold(
      maxWidth: 900,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          const WebSectionHeader(
            eyebrow: 'Support',
            title: 'Help & FAQ',
            subtitle: 'Answers to the questions we are asked most.',
          ),
          const SizedBox(height: 24),
          for (final f in _faqs)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: figma.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: figma.borderHairline),
              ),
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 20),
                  childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                  expandedAlignment: Alignment.centerLeft,
                  iconColor: figma.accentGoldAmber,
                  collapsedIconColor: figma.textMuted,
                  title: Text(
                    f.q,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: figma.textHeading,
                    ),
                  ),
                  children: [
                    Text(
                      f.a,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontSize: 14.5,
                        height: 1.65,
                        color: figma.textBody,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
          const _ContactCard(),
        ],
      ),
    );
  }
}

class _DocPage extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String intro;
  final List<_DocSection> sections;
  const _DocPage({
    required this.eyebrow,
    required this.title,
    required this.intro,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final body = TextStyle(
      fontFamily: FigmaTokens.fontFamilyUiSans,
      fontSize: 15,
      height: 1.7,
      color: figma.textBody,
    );
    return WebPageScaffold(
      maxWidth: 900,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          WebSectionHeader(eyebrow: eyebrow, title: title, subtitle: intro),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
            decoration: BoxDecoration(
              color: figma.surfaceCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: figma.borderHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in sections) ...[
                  const SizedBox(height: 20),
                  Text(
                    s.heading,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: figma.textHeading,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final p in s.paragraphs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SelectableText(p, style: body),
                    ),
                  for (final b in s.bullets)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6, left: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 9, right: 10),
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: figma.accentGoldAmber,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Expanded(child: SelectableText(b, style: body)),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          const _ContactCard(),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard();

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: figma.accentGoldSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Text(
            'Still need help?',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: figma.textHeading,
            ),
          ),
          WebButton(
            label: hasSupportEmail ? 'Email $kSupportEmail' : 'Contact us',
            icon: Icons.mail_outline_rounded,
            onPressed: () {
              if (hasSupportEmail) {
                launchUrl(Uri(scheme: 'mailto', path: kSupportEmail));
              } else {
                context.go('${WebRoutes.about}#contact');
              }
            },
          ),
        ],
      ),
    );
  }
}
