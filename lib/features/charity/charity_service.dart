import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// ── Currency ──────────────────────────────────────────────────────────────────

/// Currency for new campaigns, donations and help requests.
const String kDefaultCharityCurrency = 'PKR';

/// Records saved before amounts carried a currency were always shown in
/// dollars; they keep that, so no existing amount is reinterpreted.
const String kLegacyCharityCurrency = 'USD';

const Map<String, String> kCharityCurrencies = {
  'PKR': 'Pakistani Rupee',
  'USD': 'US Dollar',
  'GBP': 'British Pound',
  'EUR': 'Euro',
  'SAR': 'Saudi Riyal',
  'AED': 'UAE Dirham',
};

String _currencyOf(Object? v) {
  final c = (v is String ? v : '').trim().toUpperCase();
  return c.isEmpty ? kLegacyCharityCurrency : c;
}

/// "Rs 12,500", "$1,200", "£40", "SAR 300".
String formatMoney(num amount, String currency, {int decimals = 0}) {
  final fixed = amount.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final whole = parts[0];
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  final n = parts.length > 1 ? '$b.${parts[1]}' : b.toString();
  final sign = amount < 0 ? '-' : '';
  switch (currency.toUpperCase()) {
    case 'PKR':
      return '${sign}Rs $n';
    case 'USD':
      return '$sign\$$n';
    case 'GBP':
      return '$sign£$n';
    case 'EUR':
      return '$sign€$n';
    default:
      return '$sign${currency.toUpperCase()} $n';
  }
}

/// Short symbol for input prefixes: "Rs", "$", "£", "€", "SAR".
String currencySymbol(String currency) {
  switch (currency.toUpperCase()) {
    case 'PKR':
      return 'Rs';
    case 'USD':
      return '\$';
    case 'GBP':
      return '£';
    case 'EUR':
      return '€';
    default:
      return currency.toUpperCase();
  }
}

// ── Models ────────────────────────────────────────────────────────────────────

class CharityCause {
  final String id;
  final String title;
  final String description;
  final String category;
  final double goal;
  final double raised;
  final String status;
  final bool verified;
  final String createdBy;
  final String? imageUrl;
  final String? orgName;
  final String? bankDetails;
  final String currency;
  final DateTime createdAt;

  const CharityCause({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.goal,
    required this.raised,
    required this.status,
    required this.verified,
    required this.createdBy,
    this.imageUrl,
    this.orgName,
    this.bankDetails,
    this.currency = kLegacyCharityCurrency,
    required this.createdAt,
  });

  factory CharityCause.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CharityCause(
      id: doc.id,
      title: d['title'] ?? '',
      description: d['description'] ?? '',
      category: d['category'] ?? 'General',
      goal: (d['goal'] ?? 0).toDouble(),
      raised: (d['raised'] ?? 0).toDouble(),
      status: d['status'] ?? 'pending',
      verified: d['verified'] ?? false,
      createdBy: d['createdBy'] ?? '',
      imageUrl: d['imageUrl'],
      orgName: d['orgName'],
      bankDetails: d['bankDetails'],
      currency: _currencyOf(d['currency']),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  String money(num v) => formatMoney(v, currency);

  Map<String, dynamic> toMap() => {
    'title': title,
    'description': description,
    'category': category,
    'goal': goal,
    'raised': raised,
    'status': status,
    'verified': verified,
    'createdBy': createdBy,
    'imageUrl': imageUrl,
    'orgName': orgName,
    'bankDetails': bankDetails,
    'currency': currency,
    'createdAt': FieldValue.serverTimestamp(),
  };

  double get progress => goal > 0 ? (raised / goal).clamp(0.0, 1.0) : 0.0;
  int get progressPct => (progress * 100).round();
}

class CharityDonation {
  final String id;
  final String causeId;
  final String userId;
  final String userName;
  final double amount;
  final bool anonymous;
  final String? message;
  final String? screenshotUrl;
  final String status;
  final String currency;
  final DateTime createdAt;

  const CharityDonation({
    required this.id,
    required this.causeId,
    required this.userId,
    required this.userName,
    required this.amount,
    required this.anonymous,
    this.message,
    this.screenshotUrl,
    this.status = 'pending',
    this.currency = kLegacyCharityCurrency,
    required this.createdAt,
  });

  factory CharityDonation.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CharityDonation(
      id: doc.id,
      causeId: d['causeId'] ?? '',
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      amount: (d['amount'] ?? 0).toDouble(),
      anonymous: d['anonymous'] ?? false,
      message: d['message'],
      screenshotUrl: d['screenshotUrl'],
      status: d['status'] ?? 'pending',
      currency: _currencyOf(d['currency']),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  String money(num v) => formatMoney(v, currency);
}

class CharityRequest {
  final String id;
  final String userId;
  final String userName;
  final String firstName;
  final String lastName;
  final String fatherName;
  final String address;
  final String title;
  final String description;
  final double amountNeeded;
  final double amountReceived;
  final String category;
  final String customCategory;
  final String status;
  final String? contactInfo;
  final String? email;
  final String? accountDetails;
  final String? cnicFrontUrl;
  final String? cnicBackUrl;
  final List<String> proofImages;
  final List<String> documents;
  final String currency;
  final DateTime createdAt;

  const CharityRequest({
    required this.id,
    required this.userId,
    required this.userName,
    this.firstName = '',
    this.lastName = '',
    this.fatherName = '',
    this.address = '',
    required this.title,
    required this.description,
    required this.amountNeeded,
    required this.amountReceived,
    required this.category,
    this.customCategory = '',
    required this.status,
    this.contactInfo,
    this.email,
    this.accountDetails,
    this.cnicFrontUrl,
    this.cnicBackUrl,
    this.proofImages = const [],
    this.documents = const [],
    this.currency = kLegacyCharityCurrency,
    required this.createdAt,
  });

  factory CharityRequest.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CharityRequest(
      id: doc.id,
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      firstName: d['firstName'] ?? '',
      lastName: d['lastName'] ?? '',
      fatherName: d['fatherName'] ?? '',
      address: d['address'] ?? '',
      title: d['title'] ?? '',
      description: d['description'] ?? '',
      amountNeeded: (d['amountNeeded'] ?? 0).toDouble(),
      amountReceived: (d['amountReceived'] ?? 0).toDouble(),
      category: d['category'] ?? 'General',
      customCategory: d['customCategory'] ?? '',
      status: d['status'] ?? 'pending',
      contactInfo: d['contactInfo'],
      email: d['email'],
      accountDetails: d['accountDetails'],
      cnicFrontUrl: d['cnicFrontUrl'],
      cnicBackUrl: d['cnicBackUrl'],
      proofImages: List<String>.from(d['proofImages'] ?? []),
      documents: List<String>.from(d['documents'] ?? []),
      currency: _currencyOf(d['currency']),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  double get progress =>
      amountNeeded > 0 ? (amountReceived / amountNeeded).clamp(0.0, 1.0) : 0.0;

  String money(num v) => formatMoney(v, currency);
}

// ── Service ───────────────────────────────────────────────────────────────────

class CharityService {
  CharityService._();
  static final CharityService instance = CharityService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser?.uid ?? '';

  // ── Causes ────────────────────────────────────────────────────────────────

  Stream<List<CharityCause>> watchActiveCauses({String? category}) {
    Query q = _db
        .collection('charity_causes')
        .where('status', isEqualTo: 'active');
    if (category != null && category != 'All') {
      q = q.where('category', isEqualTo: category);
    }
    return q
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => withoutDuplicates(s.docs.map(CharityCause.fromDoc)));
  }

  /// The same campaign saved twice (same title, category, goal and amount
  /// raised) is listed once; the newest copy wins.
  static List<CharityCause> withoutDuplicates(Iterable<CharityCause> list) {
    final seen = <String>{};
    return [
      for (final c in list)
        if (seen.add(
          '${c.title.trim().toLowerCase()}|${c.category}|${c.goal}|${c.raised}',
        ))
          c,
    ];
  }

  Stream<List<CharityCause>> watchMyCauses() {
    if (_uid.isEmpty) return Stream.value([]);
    return _db
        .collection('charity_causes')
        .where('createdBy', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(CharityCause.fromDoc).toList());
  }

  Stream<CharityCause?> watchCause(String causeId) {
    return _db
        .collection('charity_causes')
        .doc(causeId)
        .snapshots()
        .map((d) => d.exists ? CharityCause.fromDoc(d) : null);
  }

  Future<String> createCause({
    required String title,
    required String description,
    required String category,
    required double goal,
    String? imageUrl,
    String? orgName,
    String? bankDetails,
  }) async {
    final ref = _db.collection('charity_causes').doc();
    await ref.set({
      'title': title,
      'description': description,
      'category': category,
      'goal': goal,
      'raised': 0.0,
      // Campaigns from users wait for an admin; the rules only accept
      // pending, unverified campaigns from non-admins.
      'status': 'pending',
      'verified': false,
      'createdBy': _uid,
      'imageUrl': imageUrl,
      'orgName': orgName,
      'bankDetails': bankDetails,
      'currency': kDefaultCharityCurrency,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  // ── Donations ────────────────────────────────────────────────────────────

  /// Files a pending donation and returns its id (the donor's reference).
  Future<String> donate({
    required String causeId,
    required double amount,
    bool anonymous = false,
    String? message,
    String? screenshotUrl,
    String currency = kDefaultCharityCurrency,
  }) async {
    if (_uid.isEmpty) {
      throw StateError('You must be signed in to donate');
    }
    final user = await _db.collection('users').doc(_uid).get();
    final userName = (user.data()?['name'] ?? 'Anonymous') as String;

    // The payment screenshot can show bank details, so it is stored in
    // charity_donation_proofs, which only the donor and admins can read.
    // The donation itself only says whether a proof exists.
    final ref = _db.collection('charity_donations').doc();
    final batch = _db.batch()
      ..set(ref, {
        'causeId': causeId,
        'userId': _uid,
        'userName': userName,
        'amount': amount,
        'anonymous': anonymous,
        'message': message,
        'hasProof': screenshotUrl != null && screenshotUrl.isNotEmpty,
        'currency': currency,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    if (screenshotUrl != null && screenshotUrl.isNotEmpty) {
      batch.set(_db.collection('charity_donation_proofs').doc(ref.id), {
        'donationId': ref.id,
        'userId': _uid,
        'image': screenshotUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    return ref.id;
  }

  /// Admin: records a gift received outside the app as an approved
  /// donation and adds it to the cause in the same batch.
  Future<void> addApprovedDonation({
    required String causeId,
    required String userName,
    required double amount,
  }) async {
    final batch = _db.batch()
      ..set(_db.collection('charity_donations').doc(), {
        'causeId': causeId,
        'userId': _uid,
        'userName': userName,
        'amount': amount,
        'anonymous': false,
        'status': 'approved',
        'createdAt': FieldValue.serverTimestamp(),
      });
    if (causeId.isNotEmpty) {
      batch.update(_db.collection('charity_causes').doc(causeId), {
        'raised': FieldValue.increment(amount),
      });
    }
    await batch.commit();
  }

  /// Admin: deletes a donation. An approved one is first subtracted from
  /// its cause, so the campaign total stays correct; its private payment
  /// proof is deleted with it.
  Future<void> deleteDonation(String donationId) async {
    await _db.runTransaction((tx) async {
      final ref = _db.collection('charity_donations').doc(donationId);
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final d = snap.data()!;
      final amount = d['amount'] is num ? (d['amount'] as num).toDouble() : 0.0;
      final causeId = d['causeId'] as String? ?? '';
      final counted = d['status'] == 'approved' || d['status'] == 'completed';
      DocumentReference<Map<String, dynamic>>? causeRef;
      if (counted && causeId.isNotEmpty && amount > 0) {
        causeRef = _db.collection('charity_causes').doc(causeId);
        if (!(await tx.get(causeRef)).exists) causeRef = null;
      }
      if (causeRef != null) {
        tx.update(causeRef, {'raised': FieldValue.increment(-amount)});
      }
      tx.delete(_db.collection('charity_donation_proofs').doc(donationId));
      tx.delete(ref);
    });
  }

  /// Public supporters list: approved donations only (the rules hide
  /// pending and rejected ones from everyone but the donor and admins).
  /// Sorted here so the query needs no composite index.
  Stream<List<CharityDonation>> watchDonations(String causeId) {
    return _db
        .collection('charity_donations')
        .where('causeId', isEqualTo: causeId)
        .where('status', isEqualTo: 'approved')
        .limit(100)
        .snapshots()
        .map((s) {
          final list = s.docs.map(CharityDonation.fromDoc).toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list.take(50).toList();
        });
  }

  Stream<List<CharityDonation>> watchMyDonations() {
    if (_uid.isEmpty) return Stream.value([]);
    return _db
        .collection('charity_donations')
        .where('userId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(CharityDonation.fromDoc).toList());
  }

  // ── Requests ─────────────────────────────────────────────────────────────

  Stream<List<CharityRequest>> watchRequests({String? category}) {
    Query q = _db
        .collection('charity_requests')
        .where('status', isEqualTo: 'active');
    if (category != null && category != 'All') {
      q = q.where('category', isEqualTo: category);
    }
    return q
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(CharityRequest.fromDoc).toList());
  }

  Stream<List<CharityRequest>> watchMyRequests() {
    if (_uid.isEmpty) return Stream.value([]);
    return _db
        .collection('charity_requests')
        .where('userId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(CharityRequest.fromDoc).toList());
  }

  Future<String> createRequest({
    required String title,
    required String description,
    required double amountNeeded,
    required String category,
    String customCategory = '',
    String? contactInfo,
    String? email,
    String? accountDetails,
    String firstName = '',
    String lastName = '',
    String fatherName = '',
    String address = '',
    String? cnicFrontUrl,
    String? cnicBackUrl,
    List<String> proofImages = const [],
    List<String> documents = const [],
  }) async {
    if (_uid.isEmpty) {
      throw StateError('You must be signed in to apply for charity');
    }
    final user = await _db.collection('users').doc(_uid).get();
    final userName = (user.data()?['name'] ?? 'Anonymous') as String;

    final ref = _db.collection('charity_requests').doc();
    await ref.set({
      'userId': _uid,
      'userName': userName,
      'firstName': firstName,
      'lastName': lastName,
      'fatherName': fatherName,
      'address': address,
      'title': title,
      'description': description,
      'amountNeeded': amountNeeded,
      'amountReceived': 0.0,
      'currency': kDefaultCharityCurrency,
      'category': category,
      'customCategory': customCategory,
      // Requests are verified before they go live: the admin panel approves
      // them (pending -> approved) and creates the public verified cause.
      'status': 'pending',
      'contactInfo': contactInfo,
      'email': email,
      'accountDetails': accountDetails,
      'cnicFrontUrl': cnicFrontUrl,
      'cnicBackUrl': cnicBackUrl,
      'proofImages': proofImages,
      'documents': documents,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> contributeToRequest(String requestId, double amount) async {
    final ref = _db.collection('charity_requests').doc(requestId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final current = (snap.data()?['amountReceived'] ?? 0.0).toDouble();
      tx.update(ref, {'amountReceived': current + amount});
    });
  }

  Future<void> closeRequest(String requestId) async {
    await _db.collection('charity_requests').doc(requestId).update({
      'status': 'closed',
    });
  }

  /// Publishes a request as a campaign, once: a transaction that skips an
  /// already-approved request, so a double tap cannot create two campaigns.
  Future<void> approveRequest(String requestId) async {
    double toDouble(Object? v) =>
        v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0.0;
    await _db.runTransaction((tx) async {
      final ref = _db.collection('charity_requests').doc(requestId);
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final d = snap.data()!;
      if (d['status'] == 'approved') return;
      tx.set(_db.collection('charity_causes').doc(), {
        'title': d['title'] ?? '',
        'description': d['description'] ?? '',
        'category': d['category'] ?? 'General',
        'goal': toDouble(d['amountNeeded']),
        'raised': toDouble(d['amountReceived']),
        'currency': _currencyOf(d['currency']),
        'status': 'active',
        'verified': true,
        'createdBy': d['userId'] ?? '',
        'imageUrl': null,
        'orgName': null,
        'bankDetails': d['accountDetails'],
        'sourceRequestId': requestId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(ref, {'status': 'approved'});
    });
  }

  Future<void> rejectRequest(String requestId) async {
    await _db.collection('charity_requests').doc(requestId).update({
      'status': 'rejected',
    });
  }

  // ── Stats ────────────────────────────────────────────────────────────────

  Future<Map<String, double>> getStats() async {
    final causesSnap = await _db
        .collection('charity_causes')
        .where('status', isEqualTo: 'active')
        .get();
    final totalRaised = causesSnap.docs.fold<double>(
      0,
      (total, d) => total + ((d.data()['raised'] ?? 0).toDouble()),
    );
    return {
      'totalCauses': causesSnap.docs.length.toDouble(),
      'totalRaised': totalRaised,
    };
  }

  // ── Admin: Watch All ─────────────────────────────────────────────────────

  Stream<QuerySnapshot> watchAllDonations() {
    return _db
        .collection('charity_donations')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> watchAllCauses() {
    return _db
        .collection('charity_causes')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> watchAllRequests() {
    return _db
        .collection('charity_requests')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}
