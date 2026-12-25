import 'package:ask_iman/features/charity/charity_service.dart';
import 'package:ask_iman/features/charity/donate_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatMoney uses each currency and groups thousands', () {
    expect(formatMoney(12500, 'PKR'), 'Rs 12,500');
    expect(formatMoney(1200, 'USD'), '\$1,200');
    expect(formatMoney(40, 'GBP'), '£40');
    expect(formatMoney(300, 'SAR'), 'SAR 300');
    expect(formatMoney(2.5, 'PKR', decimals: 2), 'Rs 2.50');
    expect(formatMoney(999, 'pkr'), 'Rs 999');
  });

  test('records without a currency keep showing dollars', () {
    expect(kLegacyCharityCurrency, 'USD');
    expect(kDefaultCharityCurrency, 'PKR');
  });

  test('preset amounts match the currency', () {
    expect(presetAmounts('PKR').first, 500);
    expect(presetAmounts('USD').first, 5);
    expect(presetAmounts('SAR'), isNotEmpty);
  });

  test('WhatsApp receipt message carries the reference', () {
    final t = donationWhatsAppText(
      reference: 'abc123',
      campaign: 'Flood Relief',
      amount: 'Rs 1,000',
      proofAttached: false,
    );
    expect(t, contains('abc123'));
    expect(t, contains('Flood Relief'));
    expect(t, contains('Rs 1,000'));
    expect(t, isNot(contains('—')));
  });
}
