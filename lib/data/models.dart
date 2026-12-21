import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

enum Role { admin, intern, unknown }

enum Status { pending, approved, declined }

/// A user: Firestore `users/{uid}`. Interns and admins share one shape.
class AppUser {
  final String uid;
  final Role role;
  final Status status; // interns wait for admin approval; admins are approved
  final String name;
  final String email;
  final String? programId;
  // Intern fields
  final String school;
  final String course;
  final int requiredHours;
  // Admin fields
  final String company;
  final String position;
  final DateTime? createdAt;
  final String?
  photo; // small JPEG, base64 (kept in Firestore to stay on the free plan)

  const AppUser({
    required this.uid,
    required this.role,
    required this.status,
    required this.name,
    required this.email,
    required this.programId,
    this.school = '',
    this.course = '',
    this.requiredHours = 0,
    this.company = '',
    this.position = '',
    this.createdAt,
    this.photo,
  });

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return AppUser(
      uid: doc.id,
      role: switch (d['role']) {
        'admin' => Role.admin,
        'intern' => Role.intern,
        _ => Role.unknown,
      },
      status: switch (d['status']) {
        'approved' => Status.approved,
        'declined' => Status.declined,
        _ => Status.pending,
      },
      name: (d['name'] ?? '') as String,
      email: (d['email'] ?? '') as String,
      programId: d['programId'] as String?,
      school: (d['school'] ?? '') as String,
      course: (d['course'] ?? '') as String,
      requiredHours: (d['requiredHours'] as num?)?.toInt() ?? 0,
      company: (d['company'] ?? '') as String,
      position: (d['position'] ?? '') as String,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      photo: d['photo'] as String?,
    );
  }

  bool get isAdmin => role == Role.admin;
  String get firstName => name.trim().split(RegExp(r'\s+')).first;
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final s = parts.take(2).map((w) => w[0].toUpperCase()).join();
    return s.isEmpty ? '?' : s;
  }
}

/// The admin's OJT program: `programs/{id}`. Holds the shift and office.
class Program {
  final String id;
  final String name; // company / office name
  final String adminUid;
  final String code; // intern invite code
  final int startMinutes; // minutes after midnight, e.g. 8:00 AM = 480
  final int endMinutes;
  final int lunchMinutes;
  final double? officeLat;
  final double? officeLng;
  final int officeRadius; // metres

  /// Whether the 12:00–1:00 PM lunch hour counts toward OJT hours. When
  /// false (the default), the part of a day inside 12:00–1:00 PM is left out.
  final bool countLunch;

  const Program({
    required this.id,
    required this.name,
    required this.adminUid,
    required this.code,
    required this.startMinutes,
    required this.endMinutes,
    required this.lunchMinutes,
    this.officeLat,
    this.officeLng,
    this.officeRadius = 150,
    this.countLunch = false,
  });

  factory Program.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    final office = d['office'] is Map
        ? Map<String, dynamic>.from(d['office'])
        : null;
    return Program(
      id: doc.id,
      name: (d['name'] ?? '') as String,
      adminUid: (d['adminUid'] ?? '') as String,
      code: (d['code'] ?? '') as String,
      startMinutes: (d['startMinutes'] as num?)?.toInt() ?? 480,
      endMinutes: (d['endMinutes'] as num?)?.toInt() ?? 1020,
      lunchMinutes: (d['lunchMinutes'] as num?)?.toInt() ?? 60,
      officeLat: (office?['lat'] as num?)?.toDouble(),
      officeLng: (office?['lng'] as num?)?.toDouble(),
      officeRadius: (office?['radius'] as num?)?.toInt() ?? 150,
      countLunch: d['countLunch'] == true,
    );
  }

  bool get hasOffice => officeLat != null && officeLng != null;

  /// Late = Time In after the shift start.
  bool isLate(DateTime timeIn) =>
      timeIn.hour * 60 + timeIn.minute > startMinutes;

  /// Distance in metres from the office, or null if no office is set.
  double? distanceFromOffice(PunchMark m) {
    if (!hasOffice || !m.ok) return null;
    return _haversine(officeLat!, officeLng!, m.lat!, m.lng!);
  }

  /// "At office" / "1.2 km from office" / null when unknown.
  String? placeLabel(PunchMark? m) {
    if (m == null) return null;
    final d = distanceFromOffice(m);
    if (d == null) return null;
    if (d <= officeRadius) return 'At office';
    return d >= 1000
        ? '${(d / 1000).toStringAsFixed(1)} km from office'
        : '${d.round()} m from office';
  }

  /// Hours rendered for a day: time between punches, minus the part that
  /// falls inside the 12:00–1:00 PM lunch hour unless the admin counts lunch.
  Duration rendered(DayRecord r) {
    final w = r.span;
    if (w == null || w.isNegative) return Duration.zero;
    if (countLunch) return w;
    final a = r.timeIn!.at!, b = r.timeOut!.at!;
    final ls = DateTime(a.year, a.month, a.day, 12);
    final le = ls.add(const Duration(hours: 1));
    final from = a.isAfter(ls) ? a : ls, to = b.isBefore(le) ? b : le;
    final lunch = to.isAfter(from) ? to.difference(from) : Duration.zero;
    return w - lunch;
  }

  /// One line explaining how lunch is treated, for screens and printouts.
  String get lunchNote => countLunch
      ? 'Lunch (12:00-1:00 PM) is counted in the hours.'
      : 'Hours leave out lunch (12:00-1:00 PM).';

  static double _haversine(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371000.0;
    double rad(double d) => d * pi / 180;
    final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(rad(lat1)) * cos(rad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
    return 2 * r * asin(sqrt(a));
  }
}

/// Why a location could not be read.
enum LocationProblem {
  servicesOff, // phone's Location switch is off
  denied, // user tapped "Don't allow" (can be asked again)
  blocked, // denied permanently; only Settings can change it
  notFound, // allowed, but no GPS fix in time
}

/// One punch (Time In or Time Out): when, and where if GPS worked.
class PunchMark {
  final DateTime? at; // set by the server clock
  final bool ok;
  final double? lat;
  final double? lng;
  final int? acc;
  final String? msg;
  final LocationProblem? problem; // why there is no position (not stored)

  const PunchMark({
    this.at,
    required this.ok,
    this.lat,
    this.lng,
    this.acc,
    this.msg,
    this.problem,
  });

  factory PunchMark.fromMap(Map<String, dynamic> m) => PunchMark(
    // A punch just written may not have its server time yet.
    at: (m['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    ok: (m['ok'] ?? false) as bool,
    lat: (m['lat'] as num?)?.toDouble(),
    lng: (m['lng'] as num?)?.toDouble(),
    acc: (m['acc'] as num?)?.toInt(),
    msg: m['msg'] as String?,
  );

  /// Map for writing; `at` is always the server's time, never the phone's.
  Map<String, dynamic> toWriteMap() => {
    'at': FieldValue.serverTimestamp(),
    'ok': true, // punches are only saved with a position
    'lat': lat,
    'lng': lng,
    'acc': acc,
  };

  String get where => ok
      ? '${lat!.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)} · ±${acc ?? 0} m'
      : (msg ?? 'Location unavailable');
}

/// One intern's record for one day: `punches/{uid}_{yyyy-MM-dd}`.
class DayRecord {
  final String id;
  final String uid;
  final String name;
  final String programId;
  final String date; // yyyy-MM-dd
  final PunchMark? timeIn;
  final PunchMark? timeOut;
  final bool imported; // added by the admin from an old DTR file

  const DayRecord({
    required this.id,
    required this.uid,
    required this.name,
    required this.programId,
    required this.date,
    required this.timeIn,
    required this.timeOut,
    this.imported = false,
  });

  factory DayRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return DayRecord(
      id: doc.id,
      uid: (d['uid'] ?? '') as String,
      name: (d['name'] ?? '') as String,
      programId: (d['programId'] ?? '') as String,
      date: (d['date'] ?? '') as String,
      timeIn: d['timeIn'] is Map
          ? PunchMark.fromMap(Map<String, dynamic>.from(d['timeIn']))
          : null,
      timeOut: d['timeOut'] is Map
          ? PunchMark.fromMap(Map<String, dynamic>.from(d['timeOut']))
          : null,
      imported: d['imported'] == true,
    );
  }

  /// Time between Time In and Time Out (lunch not removed).
  Duration? get span => (timeIn?.at != null && timeOut?.at != null)
      ? timeOut!.at!.difference(timeIn!.at!)
      : null;
}
