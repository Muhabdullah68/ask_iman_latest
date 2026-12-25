// lib/features/charity/donate_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Donation form (app and website).
//
// Flow: choose a campaign -> pick or type an amount (in the campaign's
// currency) -> optional message / anonymous -> receipt: attach a screenshot
// now, or send it on WhatsApp afterwards -> Confirm. The donation is saved as
// "pending" and only counts toward the campaign once an admin verifies it.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import 'charity_service.dart';

/// Ask Iman's WhatsApp number for donation receipts (same number as
/// Profile > WhatsApp Support).
const String kCharityWhatsAppNumber = '923369479196';

const _line = Color(0xFFE6DFCC);
const _field = Color(0xFFFBF9F3);
const _ink = AppColors.primaryDarkest;

List<int> presetAmounts(String currency) {
  switch (currency.toUpperCase()) {
    case 'PKR':
      return const [500, 1000, 2500, 5000, 10000];
    case 'USD':
    case 'GBP':
    case 'EUR':
      return const [5, 10, 25, 50, 100];
    default:
      return const [25, 50, 100, 250, 500];
  }
}

/// Message pre-filled in WhatsApp so the team can match the receipt.
String donationWhatsAppText({
  required String reference,
  required String campaign,
  required String amount,
  required bool proofAttached,
}) {
  return 'Assalamu alaikum. I have made a donation through Ask Iman.\n'
      'Campaign: $campaign\n'
      'Amount: $amount\n'
      'Reference: $reference\n'
      '${proofAttached ? 'I also attached the receipt in the app.' : 'My payment receipt is attached.'}';
}

class DonateScreen extends StatefulWidget {
  final String? causeId;
  final String? causeTitle;
  const DonateScreen({super.key, this.causeId, this.causeTitle});

  @override
  State<DonateScreen> createState() => _DonateScreenState();
}

class _DonateScreenState extends State<DonateScreen> {
  final _svc = CharityService.instance;
  final _amountCtl = TextEditingController();
  final _messageCtl = TextEditingController();
  final _picker = ImagePicker();

  String? _causeId;

  // Streams are cached: every amount tap calls setState, and a stream built
  // inside build() re-subscribed each time and could flash a spinner.
  late final Stream<List<CharityCause>> _activeCauses = _svc
      .watchActiveCauses();
  final Map<String, Stream<CharityCause?>> _causeStreams = {};
  Stream<CharityCause?> _causeStream(String id) =>
      _causeStreams.putIfAbsent(id, () => _svc.watchCause(id));
  bool _anonymous = false;
  bool _loading = false;
  bool _submitted = false;
  // XFile, not dart:io File, so picking and reading work on the website too.
  XFile? _receipt;

  @override
  void initState() {
    super.initState();
    _causeId = widget.causeId;
    _amountCtl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amountCtl.dispose();
    _messageCtl.dispose();
    super.dispose();
  }

  double? get _amount =>
      double.tryParse(_amountCtl.text.replaceAll(',', '').trim());

  String? get _amountError {
    final a = _amount;
    if (_amountCtl.text.trim().isEmpty) return 'Choose or enter an amount';
    if (a == null) return 'Enter numbers only';
    if (a <= 0) return 'The amount must be more than zero';
    if (a > 10000000) return 'For very large gifts, please contact us first';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Donate',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: _causeId == null
            ? _CausePicker(
                stream: _activeCauses,
                onPick: (c) => setState(() {
                  _causeId = c.id;
                  _amountCtl.clear();
                }),
              )
            : StreamBuilder<CharityCause?>(
                stream: _causeStream(_causeId!),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return const _Centered(
                      icon: Icons.cloud_off_rounded,
                      text: 'This campaign could not be loaded.',
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.gold),
                    );
                  }
                  final cause = snap.data;
                  if (cause == null) {
                    return const _Centered(
                      icon: Icons.search_off_rounded,
                      text: 'This campaign is no longer available.',
                    );
                  }
                  return _form(cause);
                },
              ),
      ),
    );
  }

  Widget _form(CharityCause cause) {
    final presets = presetAmounts(cause.currency);
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CampaignSummary(
                cause: cause,
                onChange: widget.causeId == null
                    ? () => setState(() => _causeId = null)
                    : null,
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'Choose an amount',
                subtitle:
                    'Amounts are in ${kCharityCurrencies[cause.currency] ?? cause.currency}.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, c) {
                        final cols = c.maxWidth >= 420 ? 5 : 3;
                        const gap = 8.0;
                        final w = (c.maxWidth - gap * (cols - 1)) / cols;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final p in presets)
                              SizedBox(
                                width: w,
                                child: _AmountChip(
                                  label: formatMoney(p, cause.currency),
                                  selected: _amount == p.toDouble(),
                                  onTap: () {
                                    _amountCtl.text = p.toString();
                                    FocusScope.of(context).unfocus();
                                  },
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    _label('Or enter your own amount'),
                    TextField(
                      controller: _amountCtl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                      decoration:
                          _decoration(
                            hint: 'e.g. ${presets[2]}',
                            error: _submitted ? _amountError : null,
                          ).copyWith(
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(
                                left: 14,
                                right: 8,
                              ),
                              child: Text(
                                currencySymbol(cause.currency),
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(),
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Your message',
                subtitle: 'Optional. Shown with your donation once approved.',
                child: TextField(
                  controller: _messageCtl,
                  maxLines: 3,
                  maxLength: 300,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14.5,
                    color: _ink,
                  ),
                  decoration: _decoration(
                    hint: 'e.g. For my late father, may Allah forgive him.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _AnonymousToggle(
                value: _anonymous,
                onChanged: (v) => setState(() => _anonymous = v),
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Payment receipt',
                subtitle:
                    'Attach your transfer screenshot now, or skip this and '
                    'send it on WhatsApp after confirming.',
                child: _ReceiptPicker(
                  file: _receipt,
                  onPick: _pickReceipt,
                  onRemove: () => setState(() => _receipt = null),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : () => _submit(cause),
                  icon: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.gold,
                          ),
                        )
                      : const Icon(Icons.volunteer_activism_rounded),
                  label: Text(
                    _amountError == null
                        ? 'Confirm donation of ${formatMoney(_amount!, cause.currency, decimals: _amount! % 1 == 0 ? 0 : 2)}'
                        : 'Confirm donation',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: AppColors.gold,
                    disabledBackgroundColor: AppColors.primaryDark.withValues(
                      alpha: 0.5,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your donation is recorded as pending. It is added to the '
                'campaign after the Ask Iman team verifies the payment.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppColors.textGrey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      t,
      style: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: _ink,
      ),
    ),
  );

  InputDecoration _decoration({String? hint, String? error}) {
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'Cairo',
        fontSize: 14,
        color: Color(0xFF8A8F8C),
      ),
      errorText: error,
      filled: true,
      fillColor: _field,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: b(_line),
      focusedBorder: b(AppColors.gold, 2),
      errorBorder: b(AppColors.error),
      focusedErrorBorder: b(AppColors.error, 2),
    );
  }

  Future<void> _pickReceipt() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (file != null && mounted) setState(() => _receipt = file);
  }

  Future<void> _submit(CharityCause cause) async {
    setState(() => _submitted = true);
    if (_amountError != null || _loading) return;
    final amount = _amount!;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      String? proof;
      if (_receipt != null) {
        final bytes = await _receipt!.readAsBytes();
        // Firestore documents are capped at 1 MB; base64 adds about a third.
        if (bytes.length > 700 * 1024) {
          throw const _UserFacing(
            'That screenshot is too large. Please crop it or send it on '
            'WhatsApp instead.',
          );
        }
        proof = base64Encode(bytes);
      }
      final message = _messageCtl.text.trim();
      final ref = await _svc.donate(
        causeId: cause.id,
        amount: amount,
        anonymous: _anonymous,
        message: message.isEmpty ? null : message,
        screenshotUrl: proof,
        currency: cause.currency,
      );
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => _SuccessSheet(
          reference: ref,
          campaign: cause.title,
          amount: formatMoney(
            amount,
            cause.currency,
            decimals: amount % 1 == 0 ? 0 : 2,
          ),
          proofAttached: proof != null,
        ),
      );
      if (mounted) Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(
            e is _UserFacing
                ? e.message
                : 'Your donation could not be saved. Please check your '
                      'connection and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _UserFacing implements Exception {
  const _UserFacing(this.message);
  final String message;
}

// ── Pieces ────────────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  const _Section({required this.title, this.subtitle, required this.child});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: _ink,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                height: 1.45,
                color: AppColors.textGrey,
              ),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _CampaignSummary extends StatelessWidget {
  const _CampaignSummary({required this.cause, this.onChange});
  final CharityCause cause;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final bank = (cause.bankDetails ?? '').trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, Color(0xFF16523D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cause.category.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFF3D58A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cause.title,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 18,
                        height: 1.3,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              if (onChange != null)
                TextButton(
                  onPressed: onChange,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFF3D58A),
                    minimumSize: const Size(44, 40),
                  ),
                  child: const Text(
                    'Change',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: cause.progress,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              color: const Color(0xFFF3D58A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${cause.money(cause.raised)} raised of ${cause.money(cause.goal)} '
            '(${cause.progressPct}%)',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          if (bank.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.account_balance_outlined,
                    color: Color(0xFFF3D58A),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Send your donation to',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11.5,
                            color: Colors.white70,
                          ),
                        ),
                        SelectableText(
                          bank,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy account details',
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    color: Colors.white,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: bank));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Account details copied')),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AmountChip extends StatelessWidget {
  const _AmountChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryDark : _field,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.gold : _line,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: AppColors.gold,
                  ),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : _ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnonymousToggle extends StatelessWidget {
  const _AnonymousToggle({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: SwitchListTile.adaptive(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.gold,
        activeTrackColor: AppColors.primaryDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Donate anonymously',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        subtitle: const Text(
          'Your name is hidden from the public supporters list. The team '
          'still sees it to verify the payment.',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12.5,
            color: AppColors.textGrey,
          ),
        ),
      ),
    );
  }
}

class _ReceiptPicker extends StatelessWidget {
  const _ReceiptPicker({
    required this.file,
    required this.onPick,
    required this.onRemove,
  });
  final XFile? file;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (file == null) {
      return OutlinedButton.icon(
        onPressed: onPick,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        label: const Text(
          'Attach screenshot (optional)',
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: _line, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _field,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gold),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: FutureBuilder(
              future: file!.readAsBytes(),
              builder: (context, snap) => snap.hasData
                  ? Image.memory(
                      snap.data!,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    )
                  : const SizedBox(width: 56, height: 56),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Screenshot attached',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
          ),
          TextButton(onPressed: onPick, child: const Text('Replace')),
          IconButton(
            tooltip: 'Remove screenshot',
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}

class _SuccessSheet extends StatelessWidget {
  const _SuccessSheet({
    required this.reference,
    required this.campaign,
    required this.amount,
    required this.proofAttached,
  });
  final String reference;
  final String campaign;
  final String amount;
  final bool proofAttached;

  Future<void> _openWhatsApp(BuildContext context) async {
    final text = donationWhatsAppText(
      reference: reference,
      campaign: campaign,
      amount: amount,
      proofAttached: proofAttached,
    );
    final uri = Uri.parse(
      'https://wa.me/$kCharityWhatsAppNumber?text=${Uri.encodeComponent(text)}',
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp could not be opened.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.primaryDark,
              size: 52,
            ),
            const SizedBox(height: 10),
            const Text(
              'JazakAllah Khair!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: _ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Your donation of $amount to "$campaign" is pending '
              'verification.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                height: 1.5,
                color: AppColors.textGrey,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _field,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _line),
              ),
              child: Row(
                children: [
                  const Text(
                    'Reference  ',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12.5,
                      color: AppColors.textGrey,
                    ),
                  ),
                  Expanded(
                    child: SelectableText(
                      reference,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy reference',
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: reference)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => _openWhatsApp(context),
                icon: const Icon(Icons.chat_rounded),
                label: Text(
                  proofAttached
                      ? 'Message us on WhatsApp'
                      : 'Send receipt on WhatsApp',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1FA855),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Done',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CausePicker extends StatelessWidget {
  const _CausePicker({required this.stream, required this.onPick});
  final Stream<List<CharityCause>> stream;
  final ValueChanged<CharityCause> onPick;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CharityCause>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return const _Centered(
            icon: Icons.cloud_off_rounded,
            text: 'Campaigns could not be loaded.',
          );
        }
        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          );
        }
        final causes = snap.data!;
        if (causes.isEmpty) {
          return const _Centered(
            icon: Icons.volunteer_activism_outlined,
            text: 'There are no active campaigns right now.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          itemCount: causes.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            if (i == 0) {
              return const Text(
                'Choose a campaign',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: _ink,
                ),
              );
            }
            final c = causes[i - 1];
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onPick(c),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _line),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.title,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: _ink,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: c.progress,
                                    minHeight: 6,
                                    backgroundColor: const Color(0xFFEFE9DA),
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${c.category} · ${c.money(c.raised)} of ${c.money(c.goal)}',
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12.5,
                                    color: AppColors.textGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.primaryDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.gold),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 15,
                color: AppColors.textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
