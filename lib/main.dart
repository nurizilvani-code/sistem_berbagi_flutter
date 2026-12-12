// ============================================================
// BERBAGI KEBAIKAN — Aplikasi Donasi Barang (versi 1 file, ramah aksesibilitas)
// Salin seluruh isi file ini ke lib/main.dart
// Akun demo: budi@gmail.com (donatur) | pelita@gmail.com (penerima) -> sandi 123456
//            admin@gmail.com (admin) -> sandi admin123
// Package: url_launcher, image_picker, google_fonts
// ============================================================

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';



void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Aktifkan pohon aksesibilitas sejak awal (pembaca layar di web).
  SemanticsBinding.instance.ensureSemantics();
  runApp(const BerbagiApp());
}

class BerbagiApp extends StatelessWidget {
  const BerbagiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Berbagi Kebaikan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scrollBehavior: const SoftScrollBehavior(),
      // Ukuran teks & animasi mengikuti pengaturan Aksesibilitas pengguna
      // (dikalikan dengan pengaturan ukuran teks dari sistem).
      builder: (context, child) {
        return ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final mq = MediaQuery.of(context);
            final system = mq.textScaler.scale(100) / 100;
            final scale = (system * appState.textScale).clamp(1.0, 2.2);
            final calm = appState.reduceMotion || mq.disableAnimations;
            timeDilation = calm ? 0.01 : 1.0;
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(scale)),
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
      home: const AuthGate(),
    );
  }
}

/// Menentukan halaman awal: Login jika belum masuk, MainShell jika sudah.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final loggedIn = appState.currentUser != null;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.97, end: 1).animate(anim),
              child: child,
            ),
          ),
          child: !loggedIn
              ? const LoginScreen(key: ValueKey('login'))
              : appState.isAdmin
                  ? AdminShell(key: ValueKey(appState.currentUser!.id))
                  : MainShell(key: ValueKey(appState.currentUser!.id)),
        );
      },
    );
  }
}

// ==================== theme.dart ====================


/// Palet ungu violet lembut yang sudah dicek kontrasnya (WCAG AA):
/// - teks utama / latar putih  : > 14 : 1
/// - teks sekunder (muted)     : > 6.8 : 1
/// - ungu utama / latar putih  : 6.6 : 1
/// - garis kolom input         : > 3.7 : 1
class AppColors {
  static const primary = Color(0xFF5B47C8);
  static const primaryDark = Color(0xFF4A38AE);
  static const primarySoft = Color(0xFFEFEBFB);
  static const accent = Color(0xFFB8326F);
  static const bg = Color(0xFFF8F6FD);
  static const text = Color(0xFF1F1B33);
  static const muted = Color(0xFF5B5772);
  static const border = Color(0xFFE2DDF1);
  static const inputBorder = Color(0xFF857FA3);
  static const whatsapp = Color(0xFF0E7C66);
  static const danger = Color(0xFFB3261E);

  static const primaryGradient = LinearGradient(
    colors: [Color(0xFF5B47C8), Color(0xFF7461D8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Rasio kontras WCAG antara dua warna.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// Menggelapkan warna secukupnya sampai terbaca (kontras >= [min]) di atas [on].
/// Dipakai agar warna kategori/status (kuning, hijau, biru muda) tetap jelas.
Color readable(Color c, {Color on = Colors.white, double min = 4.5}) {
  var hsl = HSLColor.fromColor(c);
  var cur = c;
  var i = 0;
  while (contrastRatio(cur, on) < min && hsl.lightness > 0.05 && i < 60) {
    hsl = hsl.withLightness((hsl.lightness - 0.02).clamp(0.0, 1.0));
    cur = hsl.toColor();
    i++;
  }
  return cur;
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        error: AppColors.danger,
      ),
      scaffoldBackgroundColor: AppColors.bg,
    );

    OutlineInputBorder border(Color color, [double width = 1.2]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    // Atkinson Hyperlegible: font yang dirancang untuk keterbacaan tinggi
    // (huruf mirip dibuat berbeda jelas), tetap bersih dan tidak mencolok.
    final textTheme = GoogleFonts.atkinsonHyperlegibleTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text);
    final font = GoogleFonts.atkinsonHyperlegible().fontFamily;

    return base.copyWith(
      textTheme: textTheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: AppColors.primary.withOpacity(0.06),
      focusColor: AppColors.primary.withOpacity(0.18),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: font,
          color: AppColors.text,
          fontSize: 24,
          letterSpacing: -0.3,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        border: border(AppColors.inputBorder),
        enabledBorder: border(AppColors.inputBorder),
        focusedBorder: border(AppColors.primary, 2.6),
        errorBorder: border(AppColors.danger, 1.6),
        focusedErrorBorder: border(AppColors.danger, 2.6),
        labelStyle: const TextStyle(color: AppColors.muted, fontSize: 16),
        hintStyle: const TextStyle(color: AppColors.muted),
        helperStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
        errorStyle: const TextStyle(
          color: AppColors.danger,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.atkinsonHyperlegible(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(0, 52),
          side: const BorderSide(color: AppColors.inputBorder, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.atkinsonHyperlegible(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(48, 48),
          textStyle: GoogleFonts.atkinsonHyperlegible(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.text,
        contentTextStyle: GoogleFonts.atkinsonHyperlegible(
          color: Colors.white,
          fontSize: 15,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

/// Scroll membal ala iOS (juga bisa digeser dengan mouse di browser).
class SoftScrollBehavior extends MaterialScrollBehavior {
  const SoftScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}

// ==================== models/models.dart ====================


// ======================= PENGGUNA =======================

enum UserRole { penyumbang, penerima, admin }

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.penyumbang => 'Penyumbang',
        UserRole.penerima => 'Penerima / Komunitas',
        UserRole.admin => 'Administrator',
      };

  IconData get icon => switch (this) {
        UserRole.penyumbang => Icons.volunteer_activism_rounded,
        UserRole.penerima => Icons.diversity_3_rounded,
        UserRole.admin => Icons.admin_panel_settings_rounded,
      };
}

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
    required this.address,
    required this.role,
    this.organization,
  });

  final String id;
  String name;
  final String email;
  final String password;
  String phone;
  String address;
  final UserRole role;
  String? organization;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  String get firstName => name.trim().split(' ').first;
}

// ======================= KATEGORI BARANG =======================

enum ItemCategory { buku, alatTulis, pakaian, mainan, lainnya }

extension ItemCategoryX on ItemCategory {
  String get label => switch (this) {
        ItemCategory.buku => 'Buku Bacaan',
        ItemCategory.alatTulis => 'Alat Tulis',
        ItemCategory.pakaian => 'Pakaian',
        ItemCategory.mainan => 'Mainan',
        ItemCategory.lainnya => 'Lainnya',
      };

  IconData get icon => switch (this) {
        ItemCategory.buku => Icons.menu_book_rounded,
        ItemCategory.alatTulis => Icons.edit_note_rounded,
        ItemCategory.pakaian => Icons.checkroom_rounded,
        ItemCategory.mainan => Icons.toys_rounded,
        ItemCategory.lainnya => Icons.category_rounded,
      };

  Color get color => switch (this) {
        ItemCategory.buku => const Color(0xFF3B82F6),
        ItemCategory.alatTulis => const Color(0xFFF59E0B),
        ItemCategory.pakaian => const Color(0xFFEC4899),
        ItemCategory.mainan => const Color(0xFF8B5CF6),
        ItemCategory.lainnya => const Color(0xFF14B8A6),
      };
}

enum ItemCondition { baru, sepertiBaru, layakPakai }

extension ItemConditionX on ItemCondition {
  String get label => switch (this) {
        ItemCondition.baru => 'Baru',
        ItemCondition.sepertiBaru => 'Seperti Baru',
        ItemCondition.layakPakai => 'Layak Pakai',
      };
}

// ======================= DUA PROSES PENYERAHAN =======================
// 1) Diantar oleh penyumbang ke penerima
// 2) Diambil / dijemput sendiri oleh penerima

enum DeliveryMethod { antarSendiri, dijemput }

extension DeliveryMethodX on DeliveryMethod {
  String get label => this == DeliveryMethod.antarSendiri
      ? 'Diantar penyumbang'
      : 'Diambil / dijemput penerima';

  String get shortLabel =>
      this == DeliveryMethod.antarSendiri ? 'Diantar' : 'Dijemput';

  String get hint => this == DeliveryMethod.antarSendiri
      ? 'Penyumbang mengantar\nke penerima'
      : 'Penerima mengambil\nke penyumbang';

  IconData get icon => this == DeliveryMethod.antarSendiri
      ? Icons.local_shipping_rounded
      : Icons.directions_bike_rounded;

  /// Status saat barang sedang diproses.
  String get processLabel => this == DeliveryMethod.antarSendiri
      ? 'Sedang Diantar'
      : 'Siap Diambil';

  /// Teks tombol untuk memulai proses.
  String get startAction => this == DeliveryMethod.antarSendiri
      ? 'Mulai Antar Barang'
      : 'Barang Siap Diambil';

  String get startDetail => this == DeliveryMethod.antarSendiri
      ? 'Penyumbang mengantar barang ke penerima'
      : 'Barang siap, penerima mengambil / menjemput barang';
}

// ======================= STATUS DONASI =======================
// tersedia -> diajukan -> diproses -> sampai -> selesai (diverifikasi admin)

enum DonationStatus { tersedia, diajukan, diproses, sampai, selesai }

extension DonationStatusX on DonationStatus {
  String get label => switch (this) {
        DonationStatus.tersedia => 'Tersedia',
        DonationStatus.diajukan => 'Diajukan',
        DonationStatus.diproses => 'Diproses',
        DonationStatus.sampai => 'Telah Sampai',
        DonationStatus.selesai => 'Selesai',
      };

  Color get color => switch (this) {
        DonationStatus.tersedia => const Color(0xFF5B47C8),
        DonationStatus.diajukan => const Color(0xFFF59E0B),
        DonationStatus.diproses => const Color(0xFF3B82F6),
        DonationStatus.sampai => const Color(0xFF0EA5A5),
        DonationStatus.selesai => const Color(0xFF3FA37E),
      };

  IconData get icon => switch (this) {
        DonationStatus.tersedia => Icons.inventory_2_rounded,
        DonationStatus.diajukan => Icons.hourglass_top_rounded,
        DonationStatus.diproses => Icons.local_shipping_rounded,
        DonationStatus.sampai => Icons.inventory_rounded,
        DonationStatus.selesai => Icons.verified_rounded,
      };
}

// ======================= DATA UTAMA =======================

/// Satu baris riwayat / pelacakan pada sebuah donasi.
class TrackingEvent {
  TrackingEvent({
    required this.title,
    required this.time,
    required this.icon,
    required this.color,
    this.detail,
  });

  final String title;
  final String? detail;
  final DateTime time;
  final IconData icon;
  final Color color;
}

class DonationItem {
  DonationItem({
    required this.id,
    required this.title,
    required this.category,
    required this.quantity,
    required this.condition,
    required this.description,
    required this.donorId,
    required this.donorName,
    required this.donorPhone,
    required this.location,
    required this.delivery,
    required this.createdAt,
    this.targetOrganization,
    this.status = DonationStatus.tersedia,
    this.requesterId,
    this.requesterName,
    this.requesterPhone,
    this.needId,
    List<TrackingEvent>? timeline,
  }) : timeline = timeline ?? [];

  final String id;
  final String title;
  final ItemCategory category;
  final int quantity;
  final ItemCondition condition;
  final String description;
  final String donorId;
  final String donorName;
  final String donorPhone;
  final String location;
  final DeliveryMethod delivery;
  final DateTime createdAt;
  final String? targetOrganization;
  final String? needId;
  final List<TrackingEvent> timeline;

  DonationStatus status;
  String? requesterId;
  String? requesterName;
  String? requesterPhone;

  // ---- Bukti "pesanan telah sampai" ----
  Uint8List? proofPhoto;
  String? proofNote;
  DateTime? arrivedAt;
  String? arrivedBy;
  DateTime? verifiedAt;

  bool get hasProof => arrivedAt != null;

  /// Teks status yang menyesuaikan cara penyerahan.
  String get statusText =>
      status == DonationStatus.diproses ? delivery.processLabel : status.label;
}

class NeedRequest {
  NeedRequest({
    required this.id,
    required this.title,
    required this.category,
    required this.quantity,
    required this.reason,
    required this.requesterId,
    required this.requesterName,
    required this.requesterPhone,
    required this.organization,
    required this.location,
    required this.createdAt,
    this.urgent = false,
    this.fulfilled = 0,
  });

  final String id;
  final String title;
  final ItemCategory category;
  final int quantity;
  final String reason;
  final String requesterId;
  final String requesterName;
  final String requesterPhone;
  final String organization;
  final String location;
  final DateTime createdAt;
  final bool urgent;
  int fulfilled;

  double get progress =>
      quantity == 0 ? 0.0 : (fulfilled / quantity).clamp(0.0, 1.0).toDouble();
  bool get isDone => fulfilled >= quantity;
}

class Organization {
  const Organization({
    required this.name,
    required this.description,
    required this.phone,
    required this.location,
    required this.icon,
    required this.color,
    required this.members,
  });

  final String name;
  final String description;
  final String phone;
  final String location;
  final IconData icon;
  final Color color;
  final int members;
}

// ==================== data/app_state.dart ====================



/// State aplikasi sederhana (tanpa package tambahan).
/// Data disimpan di memori. Untuk produksi, ganti dengan Firebase / API.
final appState = AppState();

class AppState extends ChangeNotifier {
  AppState() {
    _seed();
  }

  /// Nomor WhatsApp admin aplikasi (ganti dengan nomor asli).
  static const adminPhone = '6281234567890';

  final List<AppUser> _users = [];
  final List<DonationItem> donations = [];
  final List<NeedRequest> needs = [];
  final List<Organization> organizations = [];

  AppUser? currentUser;

  // ---- Pengaturan aksesibilitas ----
  double textScale = 1.0; // 1.0 normal, 1.2 besar, 1.4 sangat besar
  bool reduceMotion = false;

  void setTextScale(double v) {
    textScale = v;
    notifyListeners();
  }

  void setReduceMotion(bool v) {
    reduceMotion = v;
    notifyListeners();
  }
  int _idCounter = 100;

  String _newId() => (_idCounter++).toString();

  bool get isDonor => currentUser?.role == UserRole.penyumbang;
  bool get isRecipient => currentUser?.role == UserRole.penerima;
  bool get isAdmin => currentUser?.role == UserRole.admin;

  // ======================= AUTENTIKASI =======================

  AppUser? _findUser(String email) {
    for (final u in _users) {
      if (u.email.toLowerCase() == email.trim().toLowerCase()) return u;
    }
    return null;
  }

  /// Mengembalikan pesan error, atau null jika berhasil.
  String? login(String email, String password) {
    final user = _findUser(email);
    if (user == null) return 'Email belum terdaftar';
    if (user.password != password) return 'Kata sandi salah';
    currentUser = user;
    notifyListeners();
    return null;
  }

  String? register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String address,
    required UserRole role,
    String? organization,
  }) {
    if (_findUser(email) != null) return 'Email sudah digunakan';
    final user = AppUser(
      id: _newId(),
      name: name.trim(),
      email: email.trim(),
      password: password,
      phone: phone.trim(),
      address: address.trim(),
      role: role,
      organization: (organization?.trim().isEmpty ?? true)
          ? null
          : organization!.trim(),
    );
    _users.add(user);
    currentUser = user;
    notifyListeners();
    return null;
  }

  void updateProfile({
    required String name,
    required String phone,
    required String address,
    String? organization,
  }) {
    final u = currentUser;
    if (u == null) return;
    u.name = name.trim();
    u.phone = phone.trim();
    u.address = address.trim();
    u.organization =
        (organization?.trim().isEmpty ?? true) ? null : organization!.trim();
    notifyListeners();
  }

  void logout() {
    currentUser = null;
    notifyListeners();
  }

  // ======================= QUERY =======================

  List<DonationItem> get availableDonations =>
      donations.where((d) => d.status == DonationStatus.tersedia).toList();

  List<DonationItem> get myDonations =>
      donations.where((d) => d.donorId == currentUser?.id).toList();

  // ---- Khusus admin ----
  List<AppUser> get users => List.unmodifiable(_users);
  List<AppUser> get nonAdminUsers =>
      _users.where((u) => u.role != UserRole.admin).toList();

  List<DonationItem> donationsWithStatus(DonationStatus s) =>
      donations.where((d) => d.status == s).toList();

  /// Donasi yang sudah ada bukti sampai dan menunggu verifikasi admin.
  List<DonationItem> get waitingVerification =>
      donationsWithStatus(DonationStatus.sampai);

  /// Donasi milik saya yang sudah diajukan / diproses / sampai orang lain.
  List<DonationItem> get incomingRequests => myDonations
      .where((d) => d.status != DonationStatus.tersedia)
      .toList();

  List<DonationItem> get myRequestedItems =>
      donations.where((d) => d.requesterId == currentUser?.id).toList();

  List<NeedRequest> get openNeeds => needs.where((n) => !n.isDone).toList();

  List<NeedRequest> get myNeeds =>
      needs.where((n) => n.requesterId == currentUser?.id).toList();

  int get completedCount =>
      donations.where((d) => d.status == DonationStatus.selesai).length;

  // ======================= AKSI =======================

  DonationItem addDonation({
    required String title,
    required ItemCategory category,
    required int quantity,
    required ItemCondition condition,
    required String description,
    required String location,
    required DeliveryMethod delivery,
    String? targetOrganization,
    NeedRequest? forNeed,
  }) {
    final u = currentUser!;
    final item = DonationItem(
      id: _newId(),
      title: title.trim(),
      category: category,
      quantity: quantity,
      condition: condition,
      description: description.trim(),
      donorId: u.id,
      donorName: u.name,
      donorPhone: u.phone,
      location: location.trim(),
      delivery: delivery,
      createdAt: DateTime.now(),
      targetOrganization: targetOrganization,
      needId: forNeed?.id,
    );
    _log(item, 'Donasi dibuat', Icons.add_circle_rounded,
        const Color(0xFF5B47C8),
        detail: '${u.name} mendaftarkan ${item.quantity} pcs • '
            '${item.delivery.label}');

    // Jika menyumbang untuk kebutuhan tertentu, langsung terhubung ke penerima.
    if (forNeed != null) {
      item.status = DonationStatus.diajukan;
      item.requesterId = forNeed.requesterId;
      item.requesterName = forNeed.organization;
      item.requesterPhone = forNeed.requesterPhone;
      forNeed.fulfilled += quantity;
      _log(item, 'Diajukan untuk kebutuhan', Icons.front_hand_rounded,
          const Color(0xFFF59E0B),
          detail: 'Untuk ${forNeed.organization}');
    }

    donations.insert(0, item);
    notifyListeners();
    return item;
  }

  void _log(
    DonationItem item,
    String title,
    IconData icon,
    Color color, {
    String? detail,
  }) {
    item.timeline.add(TrackingEvent(
      title: title,
      detail: detail,
      time: DateTime.now(),
      icon: icon,
      color: color,
    ));
  }

  /// Penerima mengajukan barang.
  void requestDonation(DonationItem item) {
    final u = currentUser!;
    item.status = DonationStatus.diajukan;
    item.requesterId = u.id;
    item.requesterName = u.organization ?? u.name;
    item.requesterPhone = u.phone;
    _log(item, 'Barang diajukan', Icons.front_hand_rounded,
        DonationStatus.diajukan.color,
        detail: 'Oleh ${item.requesterName}');
    notifyListeners();
  }

  void cancelRequest(DonationItem item) {
    _log(item, 'Pengajuan dibatalkan', Icons.undo_rounded,
        const Color(0xFF7B8C87),
        detail: 'Oleh ${item.requesterName}');
    item.status = DonationStatus.tersedia;
    item.requesterId = null;
    item.requesterName = null;
    item.requesterPhone = null;
    notifyListeners();
  }

  /// PROSES: penyumbang / admin memulai proses penyerahan.
  /// - antarSendiri : penyumbang mengantar barang
  /// - dijemput     : barang siap diambil penerima
  void startProcess(DonationItem item) {
    final u = currentUser!;
    item.status = DonationStatus.diproses;
    _log(item, item.delivery.processLabel, item.delivery.icon,
        DonationStatus.diproses.color,
        detail: '${item.delivery.startDetail} (oleh ${u.name})');
    notifyListeners();
  }

  /// "Pesanan telah sampai" + dokumentasi foto.
  void confirmArrived(
    DonationItem item, {
    required Uint8List photo,
    required String note,
  }) {
    final u = currentUser!;
    item.status = DonationStatus.sampai;
    item.proofPhoto = photo;
    item.proofNote = note.trim();
    item.arrivedAt = DateTime.now();
    item.arrivedBy = u.name;
    _log(item, 'Pesanan telah sampai', Icons.inventory_rounded,
        DonationStatus.sampai.color,
        detail: 'Dikonfirmasi ${u.name} dengan dokumentasi foto');
    notifyListeners();
  }

  /// Admin memverifikasi dokumentasi dan menyelesaikan donasi.
  void verify(DonationItem item) {
    item.status = DonationStatus.selesai;
    item.verifiedAt = DateTime.now();
    _log(item, 'Diverifikasi admin', Icons.verified_rounded,
        DonationStatus.selesai.color,
        detail: 'Donasi selesai & tervalidasi oleh ${currentUser?.name}');
    notifyListeners();
  }

  /// Admin menolak dokumentasi, minta unggah ulang.
  void rejectProof(DonationItem item, String reason) {
    item.status = DonationStatus.diproses;
    item.proofPhoto = null;
    item.proofNote = null;
    item.arrivedAt = null;
    item.arrivedBy = null;
    _log(item, 'Dokumentasi ditolak admin', Icons.cancel_rounded,
        const Color(0xFFE5484D),
        detail: reason.trim().isEmpty ? 'Mohon unggah ulang foto' : reason);
    notifyListeners();
  }

  void deleteDonation(DonationItem item) {
    donations.remove(item);
    notifyListeners();
  }

  NeedRequest addNeed({
    required String title,
    required ItemCategory category,
    required int quantity,
    required String reason,
    required String location,
    required bool urgent,
  }) {
    final u = currentUser!;
    final need = NeedRequest(
      id: _newId(),
      title: title.trim(),
      category: category,
      quantity: quantity,
      reason: reason.trim(),
      requesterId: u.id,
      requesterName: u.name,
      requesterPhone: u.phone,
      organization: u.organization ?? u.name,
      location: location.trim(),
      createdAt: DateTime.now(),
      urgent: urgent,
    );
    needs.insert(0, need);
    notifyListeners();
    return need;
  }

  void deleteNeed(NeedRequest need) {
    needs.remove(need);
    notifyListeners();
  }

  // ======================= DATA CONTOH =======================

  void _seed() {
    final now = DateTime.now();

    final budi = AppUser(
      id: 'u1',
      name: 'Budi Santoso',
      email: 'budi@gmail.com',
      password: '123456',
      phone: '081234567801',
      address: 'Jl. Poros Majene No. 12, Majene',
      role: UserRole.penyumbang,
    );
    final siti = AppUser(
      id: 'u2',
      name: 'Siti Aminah',
      email: 'siti@gmail.com',
      password: '123456',
      phone: '081234567802',
      address: 'Banggae, Majene',
      role: UserRole.penyumbang,
    );
    final pelita = AppUser(
      id: 'u3',
      name: 'Andi Rahma',
      email: 'pelita@gmail.com',
      password: '123456',
      phone: '081234567803',
      address: 'Pamboang, Majene',
      role: UserRole.penerima,
      organization: 'Rumah Baca Pelita',
    );
    final pesisir = AppUser(
      id: 'u4',
      name: 'Muh. Fajar',
      email: 'pesisir@gmail.com',
      password: '123456',
      phone: '081234567804',
      address: 'Sendana, Majene',
      role: UserRole.penerima,
      organization: 'Relawan Pendidikan Pesisir',
    );
    final admin = AppUser(
      id: 'admin',
      name: 'Admin Berbagi',
      email: 'admin@gmail.com',
      password: 'admin123',
      phone: adminPhone,
      address: 'Kantor Pusat, Majene',
      role: UserRole.admin,
    );
    _users.addAll([admin, budi, siti, pelita, pesisir]);

    organizations.addAll(const [
      Organization(
        name: 'Rumah Baca Pelita',
        description:
            'Taman baca gratis untuk anak-anak desa. Butuh buku cerita & buku pelajaran.',
        phone: '081234567803',
        location: 'Pamboang, Majene',
        icon: Icons.auto_stories_rounded,
        color: Color(0xFF3B82F6),
        members: 24,
      ),
      Organization(
        name: 'Relawan Pendidikan Pesisir',
        description:
            'Mengajar anak nelayan di pesisir. Menerima alat tulis dan tas sekolah.',
        phone: '081234567804',
        location: 'Sendana, Majene',
        icon: Icons.school_rounded,
        color: Color(0xFFF59E0B),
        members: 38,
      ),
      Organization(
        name: 'Komunitas Berbagi Pakaian',
        description:
            'Menyalurkan pakaian layak pakai untuk panti asuhan dan korban bencana.',
        phone: '081234567805',
        location: 'Banggae Timur, Majene',
        icon: Icons.checkroom_rounded,
        color: Color(0xFFEC4899),
        members: 52,
      ),
      Organization(
        name: 'Panti Asuhan Kasih Ibu',
        description:
            'Rumah bagi 40 anak. Membutuhkan perlengkapan sekolah dan pakaian.',
        phone: '081234567806',
        location: 'Tinambung, Polewali Mandar',
        icon: Icons.home_rounded,
        color: Color(0xFF8B5CF6),
        members: 15,
      ),
    ]);

    donations.addAll([
      DonationItem(
        id: 'd1',
        title: 'Paket Buku Cerita Anak',
        category: ItemCategory.buku,
        quantity: 25,
        condition: ItemCondition.sepertiBaru,
        description:
            'Kumpulan buku cerita bergambar dan dongeng nusantara, cocok untuk usia 5–12 tahun.',
        donorId: budi.id,
        donorName: budi.name,
        donorPhone: budi.phone,
        location: 'Majene',
        delivery: DeliveryMethod.antarSendiri,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      DonationItem(
        id: 'd2',
        title: 'Seragam SD & Kemeja Putih',
        category: ItemCategory.pakaian,
        quantity: 10,
        condition: ItemCondition.layakPakai,
        description:
            'Seragam merah putih ukuran S–M, sudah dicuci dan disetrika. Masih sangat layak.',
        donorId: siti.id,
        donorName: siti.name,
        donorPhone: siti.phone,
        location: 'Banggae, Majene',
        delivery: DeliveryMethod.dijemput,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      DonationItem(
        id: 'd3',
        title: 'Pensil, Pulpen & Penghapus',
        category: ItemCategory.alatTulis,
        quantity: 60,
        condition: ItemCondition.baru,
        description: '2 lusin pensil 2B, 2 lusin pulpen, dan 12 penghapus baru.',
        donorId: budi.id,
        donorName: budi.name,
        donorPhone: budi.phone,
        location: 'Majene',
        delivery: DeliveryMethod.antarSendiri,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      DonationItem(
        id: 'd4',
        title: 'Buku Pelajaran SMP Kurikulum Merdeka',
        category: ItemCategory.buku,
        quantity: 15,
        condition: ItemCondition.layakPakai,
        description:
            'Buku paket kelas 7–9: Matematika, IPA, Bahasa Indonesia. Ada sedikit coretan pensil.',
        donorId: siti.id,
        donorName: siti.name,
        donorPhone: siti.phone,
        location: 'Banggae, Majene',
        delivery: DeliveryMethod.dijemput,
        createdAt: now.subtract(const Duration(days: 3)),
        status: DonationStatus.diajukan,
        requesterId: pelita.id,
        requesterName: pelita.organization,
        requesterPhone: pelita.phone,
      ),
      DonationItem(
        id: 'd5',
        title: 'Jaket & Sweater Anak',
        category: ItemCategory.pakaian,
        quantity: 8,
        condition: ItemCondition.sepertiBaru,
        description: 'Jaket hangat untuk anak usia 6–10 tahun.',
        donorId: budi.id,
        donorName: budi.name,
        donorPhone: budi.phone,
        location: 'Majene',
        delivery: DeliveryMethod.dijemput,
        createdAt: now.subtract(const Duration(days: 4)),
      ),
      DonationItem(
        id: 'd6',
        title: 'Puzzle & Balok Edukasi',
        category: ItemCategory.mainan,
        quantity: 6,
        condition: ItemCondition.layakPakai,
        description: 'Mainan edukasi kayu, lengkap dan bersih.',
        donorId: siti.id,
        donorName: siti.name,
        donorPhone: siti.phone,
        location: 'Banggae, Majene',
        delivery: DeliveryMethod.antarSendiri,
        createdAt: now.subtract(const Duration(days: 5)),
      ),
    ]);

    // ---- Contoh donasi pada tahap proses berbeda ----
    final d7 = DonationItem(
      id: 'd7',
      title: 'Tas Sekolah & Kotak Pensil',
      category: ItemCategory.alatTulis,
      quantity: 12,
      condition: ItemCondition.sepertiBaru,
      description: 'Tas ransel anak dan kotak pensil, kondisi masih bagus.',
      donorId: budi.id,
      donorName: budi.name,
      donorPhone: budi.phone,
      location: 'Majene',
      delivery: DeliveryMethod.dijemput,
      createdAt: now.subtract(const Duration(days: 6)),
      status: DonationStatus.diproses,
      requesterId: pesisir.id,
      requesterName: pesisir.organization,
      requesterPhone: pesisir.phone,
    );
    final d8 = DonationItem(
      id: 'd8',
      title: 'Buku Iqra & Al-Quran Anak',
      category: ItemCategory.buku,
      quantity: 20,
      condition: ItemCondition.baru,
      description: 'Untuk TPA / TPQ, masih tersegel.',
      donorId: siti.id,
      donorName: siti.name,
      donorPhone: siti.phone,
      location: 'Banggae, Majene',
      delivery: DeliveryMethod.antarSendiri,
      createdAt: now.subtract(const Duration(days: 7)),
      status: DonationStatus.diproses,
      requesterId: pelita.id,
      requesterName: pelita.organization,
      requesterPhone: pelita.phone,
    );
    final d9 = DonationItem(
      id: 'd9',
      title: 'Kemeja & Celana Dewasa',
      category: ItemCategory.pakaian,
      quantity: 14,
      condition: ItemCondition.layakPakai,
      description: 'Pakaian dewasa bersih untuk korban banjir.',
      donorId: budi.id,
      donorName: budi.name,
      donorPhone: budi.phone,
      location: 'Majene',
      delivery: DeliveryMethod.antarSendiri,
      createdAt: now.subtract(const Duration(days: 8)),
      status: DonationStatus.sampai,
      requesterId: pesisir.id,
      requesterName: pesisir.organization,
      requesterPhone: pesisir.phone,
    )
      ..proofNote = 'Pakaian sudah kami terima dan dibagikan ke warga. (Data contoh, tanpa foto)'
      ..arrivedAt = now.subtract(const Duration(hours: 5))
      ..arrivedBy = pesisir.name;
    donations.addAll([d7, d8, d9]);

    // Riwayat awal untuk semua data contoh
    for (final d in donations) {
      d.timeline.insert(
        0,
        TrackingEvent(
          title: 'Donasi dibuat',
          detail: '${d.donorName} mendaftarkan ${d.quantity} pcs • ${d.delivery.label}',
          time: d.createdAt,
          icon: Icons.add_circle_rounded,
          color: const Color(0xFF5B47C8),
        ),
      );
      if (d.requesterId != null) {
        d.timeline.add(TrackingEvent(
          title: 'Barang diajukan',
          detail: 'Oleh ${d.requesterName}',
          time: d.createdAt.add(const Duration(hours: 4)),
          icon: Icons.front_hand_rounded,
          color: DonationStatus.diajukan.color,
        ));
      }
      if (d.status == DonationStatus.diproses ||
          d.status == DonationStatus.sampai) {
        d.timeline.add(TrackingEvent(
          title: d.delivery.processLabel,
          detail: d.delivery.startDetail,
          time: d.createdAt.add(const Duration(days: 1)),
          icon: d.delivery.icon,
          color: DonationStatus.diproses.color,
        ));
      }
      if (d.status == DonationStatus.sampai) {
        d.timeline.add(TrackingEvent(
          title: 'Pesanan telah sampai',
          detail: 'Dikonfirmasi ${d.arrivedBy}',
          time: d.arrivedAt!,
          icon: Icons.inventory_rounded,
          color: DonationStatus.sampai.color,
        ));
      }
    }

    needs.addAll([
      NeedRequest(
        id: 'n1',
        title: 'Buku Tulis & Pensil untuk 40 Siswa',
        category: ItemCategory.alatTulis,
        quantity: 40,
        fulfilled: 12,
        reason:
            'Anak-anak nelayan di kelas belajar pesisir belum punya buku tulis untuk semester baru.',
        requesterId: pesisir.id,
        requesterName: pesisir.name,
        requesterPhone: pesisir.phone,
        organization: pesisir.organization!,
        location: pesisir.address,
        createdAt: now.subtract(const Duration(hours: 6)),
        urgent: true,
      ),
      NeedRequest(
        id: 'n2',
        title: 'Buku Cerita Bergambar',
        category: ItemCategory.buku,
        quantity: 50,
        fulfilled: 30,
        reason: 'Menambah koleksi rak baca anak usia dini di Rumah Baca Pelita.',
        requesterId: pelita.id,
        requesterName: pelita.name,
        requesterPhone: pelita.phone,
        organization: pelita.organization!,
        location: pelita.address,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      NeedRequest(
        id: 'n3',
        title: 'Pakaian Layak untuk Korban Banjir',
        category: ItemCategory.pakaian,
        quantity: 100,
        fulfilled: 35,
        reason:
            'Puluhan keluarga terdampak banjir membutuhkan pakaian dewasa dan anak-anak.',
        requesterId: pesisir.id,
        requesterName: pesisir.name,
        requesterPhone: pesisir.phone,
        organization: pesisir.organization!,
        location: pesisir.address,
        createdAt: now.subtract(const Duration(days: 2)),
        urgent: true,
      ),
    ]);
  }
}

// ==================== utils/helpers.dart ====================



class WhatsApp {
  /// Ubah 0812xxxx / +62 812xxxx / 812xxxx menjadi format 62812xxxx.
  static String normalize(String phone) {
    var p = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (p.startsWith('0')) {
      p = '62${p.substring(1)}';
    } else if (p.startsWith('8')) {
      p = '62$p';
    }
    return p;
  }

  /// Membuka chat WhatsApp dengan pesan otomatis.
  static Future<void> chat(
    BuildContext context, {
    required String phone,
    required String message,
  }) async {
    final uri = Uri.parse(
      'https://wa.me/${normalize(phone)}?text=${Uri.encodeComponent(message)}',
    );
    bool ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      showSnack(context, 'Tidak dapat membuka WhatsApp', error: true);
    }
  }
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              color: error ? const Color(0xFFFF9B9E) : const Color(0xFF6EE7B7),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      ),
    );
}

String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  const bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];
  return '${date.day} ${bulan[date.month - 1]} ${date.year}';
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Ya',
  Color color = AppColors.primary,
  IconData icon = Icons.help_outline_rounded,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (ctx) => SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 76,
              height: 76,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: color),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(confirmText),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Memilih foto dokumentasi (kamera / galeri). Di web hanya galeri/file.
Future<Uint8List?> pickPhoto(BuildContext context) async {
  ImageSource? source = ImageSource.gallery;
  if (!kIsWeb) {
    source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded,
                  color: AppColors.primary),
              title: const Text('Ambil foto dengan kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded,
                  color: AppColors.primary),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (file == null) return null;
    return await file.readAsBytes();
  } catch (_) {
    if (context.mounted) {
      showSnack(context, 'Tidak dapat mengambil foto', error: true);
    }
    return null;
  }
}

// ==================== widgets/common.dart ====================


class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.category, this.size = 56});

  final ItemCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: category.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(
        category.icon,
        color: readable(category.color, min: 4.5),
        size: size * 0.5,
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.text,
    this.color = AppColors.primary,
    this.icon,
  });

  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    // Teks selalu digelapkan sampai kontras >= 5 : 1 agar terbaca jelas.
    final fg = readable(color, min: 5.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: fg,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.label});

  final DonationStatus status;
  final String? label;

  @override
  Widget build(BuildContext context) => Pill(
        text: label ?? status.label,
        color: status.color,
        icon: status.icon,
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionText,
    this.onAction,
  });

  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            ),
          ),
          if (actionText != null)
            TextButton(onPressed: onAction, child: Text(actionText!)),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 50),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: AppColors.primary),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Tombol hijau WhatsApp (hijau tua agar teks putih tetap terbaca).
class WhatsAppButton extends StatelessWidget {
  const WhatsAppButton({
    super.key,
    required this.onPressed,
    this.label = 'Chat',
    this.compact = false,
  });

  final VoidCallback onPressed;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 48.0 : 54.0;
    return SizedBox(
      height: h,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.whatsapp,
          foregroundColor: Colors.white,
          minimumSize: Size(compact ? 48 : 64, h),
          padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(compact ? 14 : 16),
          ),
        ),
        icon: Icon(Icons.chat_rounded, size: compact ? 18 : 20),
        label: Text(label, style: TextStyle(fontSize: compact ? 14 : 16)),
      ),
    );
  }
}

/// Efek tekan lembut (mengecil sedikit) seperti di iOS.
/// Bisa dijangkau dengan keyboard (Tab, Enter/Spasi), ada cincin fokus,
/// dan dibaca sebagai "tombol" oleh pembaca layar.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
    this.radius = 18,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final double radius;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  bool _focus = false;

  void _setDown(bool v) {
    if (widget.onTap == null) return;
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: enabled,
      enabled: enabled,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor:
            enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setDown(true),
          onTapUp: (_) => _setDown(false),
          onTapCancel: () => _setDown(false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down ? widget.scale : 1,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                border: _focus
                    ? Border.all(color: AppColors.primary, width: 3)
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Muncul perlahan (fade + naik sedikit) saat pertama tampil.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 14), child: child),
      ),
      child: child,
    );
  }
}

/// Kartu putih lembut, dengan efek tekan dan animasi muncul.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      child: Padding(
        padding: margin,
        child: PressScale(
          onTap: onTap,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 999,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String tip, VoidCallback? onTap) => IconButton(
          tooltip: tip,
          onPressed: onTap,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.primary.withOpacity(0.12),
            foregroundColor: AppColors.primary,
            disabledBackgroundColor: AppColors.border,
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: Icon(icon, size: 24),
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.numbers_rounded, color: AppColors.muted),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Jumlah', style: TextStyle(color: AppColors.muted)),
          ),
          btn(Icons.remove_rounded, 'Kurangi jumlah',
              value > min ? () => onChanged(value - 1) : null),
          Semantics(
            label: 'Jumlah saat ini',
            child: SizedBox(
              width: 52,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          btn(Icons.add_rounded, 'Tambah jumlah',
              value < max ? () => onChanged(value + 1) : null),
        ],
      ),
    );
  }
}

class CategorySelector extends StatelessWidget {
  const CategorySelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ItemCategory selected;
  final ValueChanged<ItemCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ItemCategory.values.map((c) {
        final active = c == selected;
        final color = readable(c.color);
        return Semantics(
          selected: active,
          child: PressScale(
            onTap: () => onChanged(c),
            radius: 14,
            scale: 0.96,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: active ? color : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: active ? color : AppColors.inputBorder,
                  width: active ? 1.6 : 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(c.icon, size: 20, color: active ? Colors.white : color),
                  const SizedBox(width: 8),
                  Text(
                    c.label,
                    style: TextStyle(
                      color: active ? Colors.white : AppColors.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Chip filter kategori horizontal (null = semua).
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ItemCategory? selected;
  final ValueChanged<ItemCategory?> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = <ItemCategory?>[null, ...ItemCategory.values];
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: SizedBox(
        height: 52,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: options.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final c = options[i];
            final active = c == selected;
            final color = readable(c?.color ?? AppColors.primary);
            return Semantics(
              selected: active,
              child: PressScale(
                onTap: () => onChanged(c),
                radius: 26,
                scale: 0.95,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? color : Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: active ? color : AppColors.inputBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        c?.icon ?? Icons.apps_rounded,
                        size: 18,
                        color: active ? Colors.white : color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        c?.label ?? 'Semua',
                        style: TextStyle(
                          color: active ? Colors.white : AppColors.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ==================== widgets/accessibility.dart ====================


/// Panel pengaturan aksesibilitas: ukuran teks dan pengurangan animasi.
Future<void> showAccessibilitySheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (_) => const _AccessibilitySheet(),
  );
}

class _AccessibilitySheet extends StatelessWidget {
  const _AccessibilitySheet();

  static const _sizes = [
    ('Normal', 1.0),
    ('Besar', 1.2),
    ('Sangat besar', 1.4),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.accessibility_new_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: const Text(
                            'Aksesibilitas',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sesuaikan tampilan agar nyaman dibaca dan dipakai.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    header: true,
                    child: const Text(
                      'Ukuran teks',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < _sizes.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _SizeOption(
                            label: _sizes[i].$1,
                            sample: 15.0 + i * 3,
                            selected: appState.textScale == _sizes[i].$2,
                            onTap: () => appState.setTextScale(_sizes[i].$2),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'Contoh tulisan: terima kasih sudah berbagi untuk sesama.',
                      style: TextStyle(height: 1.45),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SwitchListTile(
                      value: appState.reduceMotion,
                      onChanged: appState.setReduceMotion,
                      activeColor: AppColors.primary,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14),
                      title: const Text(
                        'Kurangi animasi',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Matikan gerakan dan geser otomatis pada banner.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Selesai'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SizeOption extends StatelessWidget {
  const _SizeOption({
    required this.label,
    required this.sample,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double sample;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: PressScale(
        onTap: onTap,
        radius: 16,
        scale: 0.96,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.inputBorder,
              width: selected ? 2 : 1.2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Aa',
                style: TextStyle(
                  fontSize: sample,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== widgets/cards.dart ====================


/// Kartu barang donasi.
class DonationCard extends StatelessWidget {
  const DonationCard({super.key, required this.item, this.onTap, this.footer});

  final DonationItem item;
  final VoidCallback? onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryAvatar(category: item.category, size: 62),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill(
                          text: '${item.quantity} pcs',
                          color: item.category.color,
                        ),
                        Pill(
                          text: item.condition.label,
                          color: AppColors.muted,
                        ),
                        Pill(
                          text: item.delivery.shortLabel,
                          color: AppColors.accent,
                          icon: item.delivery.icon,
                        ),
                        StatusBadge(
                          status: item.status,
                          label: item.statusText,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.person_rounded,
                            size: 14, color: AppColors.muted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${item.donorName} • ${timeAgo(item.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (footer != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// Kartu permintaan kebutuhan dengan progress bar.
class NeedCard extends StatelessWidget {
  const NeedCard({super.key, required this.need, this.actions});

  final NeedRequest need;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryAvatar(category: need.category, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      need.organization,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      timeAgo(need.createdAt),
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (need.isDone)
                const Pill(
                  text: 'Terpenuhi',
                  color: Color(0xFF3FA37E),
                  icon: Icons.verified_rounded,
                )
              else if (need.urgent)
                const Pill(
                  text: 'Mendesak',
                  color: AppColors.danger,
                  icon: Icons.local_fire_department_rounded,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            need.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            need.reason,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: need.progress,
              minHeight: 9,
              backgroundColor: AppColors.border,
              valueColor:
                  AlwaysStoppedAnimation(readable(need.category.color, min: 3.0)),
              semanticsLabel: 'Progres kebutuhan',
              semanticsValue: '${need.fulfilled} dari ${need.quantity} terkumpul',
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                '${need.fulfilled} dari ${need.quantity} terkumpul',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const Spacer(),
              const Icon(Icons.place_rounded, size: 14, color: AppColors.muted),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  need.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ),
            ],
          ),
          if (actions != null) ...[
            const SizedBox(height: 14),
            actions!,
          ],
        ],
      ),
    );
  }
}

class OrganizationTile extends StatelessWidget {
  const OrganizationTile({super.key, required this.org, required this.onChat});

  final Organization org;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: org.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(org.icon, color: org.color, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  org.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  org.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${org.members} relawan • ${org.location}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            onPressed: onChat,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.whatsapp,
            ),
            icon: const Icon(Icons.chat_rounded, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }
}

// ==================== widgets/carousel_banner.dart ====================



class BannerData {
  const BannerData({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
  });

  final String tag;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
}

/// Carousel dengan auto-slide, efek skala, dan indikator memanjang.
class CarouselBanner extends StatefulWidget {
  const CarouselBanner({
    super.key,
    required this.items,
    this.height = 172,
    this.onTap,
  });

  final List<BannerData> items;
  final double height;
  final ValueChanged<int>? onTap;

  @override
  State<CarouselBanner> createState() => _CarouselBannerState();
}

class _CarouselBannerState extends State<CarouselBanner> {
  final _controller = PageController(viewportFraction: 0.9);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      // Tidak geser otomatis bila pengguna memilih "Kurangi animasi".
      if (!mounted || appState.reduceMotion) return;
      if (MediaQuery.of(context).disableAnimations) return;
      if (!_controller.hasClients || widget.items.isEmpty) return;
      final next = (_index + 1) % widget.items.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Column(
      children: [
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => AnimatedScale(
              scale: i == _index ? 1 : 0.95,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              child: GestureDetector(
                onTap: () => widget.onTap?.call(i),
                child: _Slide(data: widget.items[i]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.items.length, (i) {
            final active = i == _index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 6,
              width: active ? 22 : 6,
              decoration: BoxDecoration(
                color: active
                    ? widget.items[i].colors.first
                    : Colors.black.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
            );
          }),
        ),
      ],
    ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.data});

  final BannerData data;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${data.tag}. ${data.title}. ${data.subtitle}',
      child: ExcludeSemantics(child: _body()),
    );
  }

  Widget _body() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          colors: data.colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              right: -34,
              top: -34,
              child: _circle(150, 0.10),
            ),
            Positioned(
              right: 50,
              bottom: -60,
              child: _circle(120, 0.08),
            ),
            Positioned(
              right: 18,
              top: 18,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: Icon(data.icon, color: Colors.white, size: 28),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      data.tag,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 220,
                    child: Text(
                      data.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        height: 1.2,
                        letterSpacing: -0.3,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 230,
                    child: Text(
                      data.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double size, double opacity) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(opacity),
        ),
      );
}

// ==================== widgets/modern_bottom_nav.dart ====================


class NavItem {
  const NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Navbar bawah ala iOS: indikator bergeser halus, ikon membesar lembut,
/// label selalu terlihat, bisa dipakai dengan keyboard & pembaca layar.
class ModernBottomNav extends StatelessWidget {
  const ModernBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth / items.length;
              return SizedBox(
                height: 64,
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeOutQuint,
                      left: currentIndex * w,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(items.length, (i) {
                        return Expanded(
                          child: _NavButton(
                            item: items[i],
                            selected: i == currentIndex,
                            onTap: () {
                              if (i != currentIndex) {
                                HapticFeedback.selectionClick();
                              }
                              onTap(i);
                            },
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: PressScale(
        onTap: onTap,
        scale: 0.93,
        radius: 22,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.1 : 1,
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutQuint,
              child: Icon(
                selected ? item.activeIcon : item.icon,
                size: 26,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pengganti IndexedStack yang ringan & lembut: halaman dibangun saat pertama
/// dibuka (lazy), halaman lama memudar keluar sambil halaman baru memudar
/// masuk (crossfade), halaman lain disembunyikan agar tidak berat.
class SoftTabStack extends StatefulWidget {
  const SoftTabStack({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<SoftTabStack> createState() => _SoftTabStackState();
}

class _SoftTabStackState extends State<SoftTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed && _prev != -1 && mounted) {
        setState(() => _prev = -1);
      }
    });
  late final Animation<double> _fade =
      CurvedAnimation(parent: _c, curve: Curves.easeInOutCubic);
  late final Animation<double> _fadeOut = ReverseAnimation(_fade);
  late final Animation<Offset> _slide =
      Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(
    CurvedAnimation(parent: _c, curve: Curves.easeOutCubic),
  );
  final Set<int> _visited = {};
  int _prev = -1;

  @override
  void initState() {
    super.initState();
    _visited.add(widget.index);
  }

  @override
  void didUpdateWidget(SoftTabStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _prev = old.index;
      _visited.add(widget.index);
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: List.generate(widget.children.length, (i) {
        if (!_visited.contains(i)) return const SizedBox.shrink();
        final active = i == widget.index;
        final leaving = i == _prev && !active;
        final visible = active || leaving;
        return Offstage(
          offstage: !visible,
          child: IgnorePointer(
            ignoring: !active,
            child: TickerMode(
              enabled: visible,
              child: FadeTransition(
                opacity: active
                    ? _fade
                    : leaving
                        ? _fadeOut
                        : const AlwaysStoppedAnimation<double>(1),
                child: SlideTransition(
                  position: active
                      ? _slide
                      : const AlwaysStoppedAnimation<Offset>(Offset.zero),
                  child: widget.children[i],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ==================== widgets/tracking.dart ====================



String _fmt(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  const bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];
  return '${d.day} ${bulan[d.month - 1]} ${d.year}, ${two(d.hour)}.${two(d.minute)}';
}

/// Pelacakan status (timeline) sebuah donasi.
class TrackingTimeline extends StatelessWidget {
  const TrackingTimeline({super.key, required this.item});

  final DonationItem item;

  @override
  Widget build(BuildContext context) {
    final events = item.timeline;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pelacakan Donasi',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 14),
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text('Belum ada aktivitas.',
                  style: TextStyle(color: AppColors.muted)),
            ),
          for (var i = 0; i < events.length; i++)
            _row(events[i], isLast: i == events.length - 1),
        ],
      ),
    );
  }

  Widget _row(TrackingEvent e, {required bool isLast}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: e.color.withOpacity(0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(e.icon, size: 16, color: readable(e.color, min: 3.0)),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  if (e.detail != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        e.detail!,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 13.5, height: 1.35),
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    _fmt(e.time),
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu dokumentasi "pesanan telah sampai".
class ProofCard extends StatelessWidget {
  const ProofCard({super.key, required this.item});

  final DonationItem item;

  void _zoom(BuildContext context) {
    final photo = item.proofPhoto;
    if (photo == null) return;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(child: Image.memory(photo, fit: BoxFit.contain)),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!item.hasProof) return const SizedBox.shrink();
    final photo = item.proofPhoto;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: DonationStatus.sampai.color.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fact_check_rounded,
                  color: DonationStatus.sampai.color, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Dokumentasi: Pesanan Telah Sampai',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
              if (item.status == DonationStatus.selesai)
                const Pill(
                  text: 'Terverifikasi',
                  color: Color(0xFF3FA37E),
                  icon: Icons.verified_rounded,
                ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _zoom(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: photo != null
                  ? Image.memory(
                      photo,
                      semanticLabel: 'Foto dokumentasi pesanan telah sampai',
                      height: 210,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      height: 120,
                      width: double.infinity,
                      color: AppColors.bg,
                      alignment: Alignment.center,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.image_not_supported_outlined,
                              color: AppColors.muted, size: 34),
                          SizedBox(height: 6),
                          Text('Foto tidak tersedia (data contoh)',
                              style: TextStyle(
                                  color: AppColors.muted, fontSize: 13.5)),
                        ],
                      ),
                    ),
            ),
          ),
          if ((item.proofNote ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              item.proofNote!,
              style: const TextStyle(height: 1.45, fontSize: 14),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Dikonfirmasi ${item.arrivedBy ?? '-'} • ${_fmt(item.arrivedAt!)}',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet "Pesanan telah sampai" + unggah dokumentasi.
Future<void> showArrivalSheet(BuildContext context, DonationItem item) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (ctx) => _ArrivalSheet(item: item, parentContext: context),
  );
}

class _ArrivalSheet extends StatefulWidget {
  const _ArrivalSheet({required this.item, required this.parentContext});

  final DonationItem item;
  final BuildContext parentContext;

  @override
  State<_ArrivalSheet> createState() => _ArrivalSheetState();
}

class _ArrivalSheetState extends State<_ArrivalSheet> {
  final _note = TextEditingController();
  Uint8List? _photo;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final bytes = await pickPhoto(context);
    if (bytes != null && mounted) setState(() => _photo = bytes);
  }

  void _submit() {
    if (_photo == null) {
      showSnack(context, 'Unggah foto dokumentasi terlebih dahulu', error: true);
      return;
    }
    appState.confirmArrived(widget.item, photo: _photo!, note: _note.text);
    Navigator.pop(context);
    showSnack(widget.parentContext,
        'Pesanan dikonfirmasi sampai. Menunggu verifikasi admin.');
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        14,
        22,
        MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Pesanan Telah Sampai',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              '"${item.title}" • ${item.delivery.label}',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pick,
              child: Container(
                height: 190,
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: _photo == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_rounded,
                              size: 38, color: AppColors.primary),
                          SizedBox(height: 8),
                          Text('Unggah foto dokumentasi',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          SizedBox(height: 2),
                          Text('Foto barang saat diterima / diserahkan',
                              style: TextStyle(
                                  color: AppColors.muted, fontSize: 13)),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(_photo!, fit: BoxFit.cover),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('Ganti foto',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 13)),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Contoh: Barang diterima lengkap dan dalam kondisi baik',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('Konfirmasi Sudah Sampai'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog admin untuk menolak dokumentasi (minta unggah ulang).
Future<void> showRejectDialog(BuildContext context, DonationItem item) async {
  final reason = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Tolak Dokumentasi?',
          style: TextStyle(fontWeight: FontWeight.w800)),
      content: TextField(
        controller: reason,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'Alasan (mis. foto kurang jelas)',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Tolak'),
        ),
      ],
    ),
  );
  final text = reason.text;
  reason.dispose();
  if (ok == true) {
    appState.rejectProof(item, text);
    if (context.mounted) {
      showSnack(context, 'Dokumentasi ditolak, penerima diminta unggah ulang');
    }
  }
}

/// Tombol aksi cepat admin sesuai status donasi.
Widget? adminQuickActions(BuildContext context, DonationItem item) {
  switch (item.status) {
    case DonationStatus.diajukan:
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () {
            appState.startProcess(item);
            showSnack(context, 'Diproses: ${item.delivery.processLabel}');
          },
          icon: Icon(item.delivery.icon, size: 18),
          label: Text(item.delivery.startAction),
        ),
      );
    case DonationStatus.diproses:
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: () => showArrivalSheet(context, item),
          icon: const Icon(Icons.inventory_rounded, size: 18),
          label: const Text('Pesanan Telah Sampai'),
        ),
      );
    case DonationStatus.sampai:
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                minimumSize: const Size(0, 48),
              ),
              onPressed: () => showRejectDialog(context, item),
              child: const Text('Tolak'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () {
                appState.verify(item);
                showSnack(context, 'Donasi diverifikasi & selesai');
              },
              icon: const Icon(Icons.verified_rounded, size: 18),
              label: const Text('Verifikasi'),
            ),
          ),
        ],
      );
    default:
      return null;
  }
}


// ==================== screens/login_screen.dart ====================


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 700));
    final error = appState.login(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) showSnack(context, error, error: true);
  }

  void _fillDemo(String email, [String password = '123456']) {
    _email.text = email;
    _password.text = password;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => showAccessibilitySheet(context),
                      icon: const Icon(Icons.accessibility_new_rounded),
                      label: const Text('Aksesibilitas'),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.volunteer_activism_rounded,
                      size: 34,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Berbagi Kebaikan',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Salurkan buku, alat tulis & pakaian layak',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 22),
                  _buildCard(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun?',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        ),
                        child: const Text(
                          'Daftar',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masuk',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            const Text(
              'Masuk sebagai penyumbang atau penerima',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
                if (!v.contains('@')) return 'Format email tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Kata Sandi',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Kata sandi minimal 6 karakter'
                  : null,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Masuk'),
            ),
            const SizedBox(height: 20),
            const SizedBox(height: 16),
            const Text(
              'Coba akun demo',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _demoButton(
                    'Donatur',
                    Icons.volunteer_activism_rounded,
                    'budi@gmail.com',
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _demoButton(
                    'Penerima',
                    Icons.diversity_3_rounded,
                    'pelita@gmail.com',
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _demoButton(
                    'Admin',
                    Icons.admin_panel_settings_rounded,
                    'admin@gmail.com',
                    password: 'admin123',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _demoButton(
    String label,
    IconData icon,
    String email, {
    String password = '123456',
  }) {
    return OutlinedButton.icon(
      onPressed: () => _fillDemo(email, password),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }
}

// ==================== screens/register_screen.dart ====================


class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _org = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.penyumbang;
  bool _obscure = true;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _org, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final error = appState.register(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      phone: _phone.text,
      address: _address.text,
      role: _role,
      organization: _role == UserRole.penerima ? _org.text : null,
    );
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    showSnack(context, 'Akun berhasil dibuat. Selamat datang!');
    Navigator.pop(context);
  }

  String? _required(String? v, String field) =>
      (v == null || v.trim().isEmpty) ? '$field wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Akun')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
          children: [
            const Text(
              'Daftar sebagai',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
            Row(
              children: const [UserRole.penyumbang, UserRole.penerima].map((r) {
                final active = r == _role;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _role = r),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: EdgeInsets.only(
                        right: r == UserRole.penyumbang ? 6 : 0,
                        left: r == UserRole.penerima ? 6 : 0,
                      ),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: active ? AppColors.primaryGradient : null,
                        color: active ? null : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: active ? Colors.transparent : AppColors.border,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            r.icon,
                            size: 32,
                            color: active ? Colors.white : AppColors.primary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            r == UserRole.penyumbang
                                ? 'Penyumbang'
                                : 'Yang Membutuhkan',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: active ? Colors.white : AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            r == UserRole.penyumbang
                                ? 'Saya ingin berbagi barang'
                                : 'Komunitas / relawan / individu',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: active
                                  ? Colors.white.withOpacity(0.9)
                                  : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) => _required(v, 'Nama'),
            ),
            if (_role == UserRole.penerima) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _org,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Komunitas / Organisasi',
                  helperText: 'Kosongkan jika mendaftar sebagai individu',
                  prefixIcon: Icon(Icons.groups_rounded),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
                if (!v.contains('@')) return 'Format email tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor WhatsApp',
                hintText: '08xxxxxxxxxx',
                prefixIcon: Icon(Icons.phone_android_rounded),
              ),
              validator: (v) {
                final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                if (digits.length < 10) return 'Nomor WhatsApp tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _address,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alamat',
                prefixIcon: Icon(Icons.home_outlined),
              ),
              validator: (v) => _required(v, 'Alamat'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Kata Sandi',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (v) => (v == null || v.length < 6)
                  ? 'Kata sandi minimal 6 karakter'
                  : null,
            ),
            const SizedBox(height: 26),
            ElevatedButton(
              onPressed: _submit,
              child: const Text('Daftar & Masuk'),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== screens/main_shell.dart ====================


/// Kerangka utama dengan navbar bawah.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final isDonor = appState.isDonor;

    final pages = <Widget>[
      HomeScreen(onNavigate: _go),
      // Tab ke-2 berbeda sesuai peran
      isDonor ? const DonationFormScreen() : const AvailableItemsScreen(),
      const NeedsScreen(),
      const HistoryScreen(),
      const ProfileScreen(),
    ];

    final items = <NavItem>[
      const NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Beranda',
      ),
      isDonor
          ? const NavItem(
              icon: Icons.volunteer_activism_outlined,
              activeIcon: Icons.volunteer_activism_rounded,
              label: 'Donasi',
            )
          : const NavItem(
              icon: Icons.inventory_2_outlined,
              activeIcon: Icons.inventory_2_rounded,
              label: 'Barang',
            ),
      const NavItem(
        icon: Icons.campaign_outlined,
        activeIcon: Icons.campaign_rounded,
        label: 'Butuh',
      ),
      const NavItem(
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        label: 'Riwayat',
      ),
      const NavItem(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Profil',
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: SoftTabStack(index: _index, children: pages),
      bottomNavigationBar: ModernBottomNav(
        items: items,
        currentIndex: _index,
        onTap: _go,
      ),
    );
  }
}

// ==================== screens/admin_screens.dart ====================


/// Kerangka utama untuk akun Admin (navbar bawah).
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      AdminDashboard(onNavigate: _go),
      const AdminDonationsScreen(),
      const AdminUsersScreen(),
      const ProfileScreen(),
    ];
    const items = <NavItem>[
      NavItem(
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
        label: 'Dasbor',
      ),
      NavItem(
        icon: Icons.inventory_2_outlined,
        activeIcon: Icons.inventory_2_rounded,
        label: 'Donasi',
      ),
      NavItem(
        icon: Icons.groups_outlined,
        activeIcon: Icons.groups_rounded,
        label: 'Pengguna',
      ),
      NavItem(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Profil',
      ),
    ];
    return Scaffold(
      extendBody: true,
      body: SoftTabStack(index: _index, children: pages),
      bottomNavigationBar: ModernBottomNav(
        items: items,
        currentIndex: _index,
        onTap: _go,
      ),
    );
  }
}

void _openDetail(BuildContext context, DonationItem item) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ItemDetailScreen(item: item)),
    );

// ======================= DASBOR =======================

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        if (user == null) return const SizedBox.shrink();
        final top = MediaQuery.of(context).padding.top;
        final waiting = appState.waitingVerification;
        final requested = appState.donationsWithStatus(DonationStatus.diajukan);
        final processing = appState.donationsWithStatus(DonationStatus.diproses);

        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.only(bottom: 130),
            children: [
              Container(
                padding: EdgeInsets.fromLTRB(20, top + 14, 20, 18),
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(28)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 24,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.admin_panel_settings_rounded,
                              color: AppColors.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Panel Admin',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'Halo, ${user.firstName}',
                                style: const TextStyle(color: Color(0xFFEDE9FF)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      waiting.isEmpty
                          ? 'Tidak ada donasi yang menunggu verifikasi'
                          : '${waiting.length} donasi menunggu verifikasi dokumentasi',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.75,
                  children: [
                    _StatTile(
                      value: '${appState.donations.length}',
                      label: 'Total Donasi',
                      icon: Icons.inventory_2_rounded,
                      color: const Color(0xFF5B47C8),
                      onTap: () => onNavigate(1),
                    ),
                    _StatTile(
                      value: '${requested.length + processing.length}',
                      label: 'Sedang Berjalan',
                      icon: Icons.local_shipping_rounded,
                      color: DonationStatus.diproses.color,
                      onTap: () => onNavigate(1),
                    ),
                    _StatTile(
                      value: '${waiting.length}',
                      label: 'Perlu Verifikasi',
                      icon: Icons.fact_check_rounded,
                      color: DonationStatus.sampai.color,
                      onTap: () => onNavigate(1),
                    ),
                    _StatTile(
                      value: '${appState.completedCount}',
                      label: 'Selesai',
                      icon: Icons.verified_rounded,
                      color: DonationStatus.selesai.color,
                      onTap: () => onNavigate(1),
                    ),
                    _StatTile(
                      value: '${appState.nonAdminUsers.length}',
                      label: 'Pengguna',
                      icon: Icons.groups_rounded,
                      color: const Color(0xFFEC4899),
                      onTap: () => onNavigate(2),
                    ),
                    _StatTile(
                      value: '${appState.openNeeds.length}',
                      label: 'Kebutuhan Aktif',
                      icon: Icons.campaign_rounded,
                      color: AppColors.accent,
                      onTap: () => onNavigate(1),
                    ),
                  ],
                ),
              ),
              SectionHeader(
                title: 'Menunggu Verifikasi',
                actionText: 'Semua donasi',
                onAction: () => onNavigate(1),
              ),
              if (waiting.isEmpty)
                const EmptyState(
                  icon: Icons.fact_check_outlined,
                  title: 'Semua sudah terverifikasi',
                  message:
                      'Donasi yang sudah dikonfirmasi sampai akan muncul di sini.',
                )
              else
                ...waiting.map(
                  (d) => DonationCard(
                    item: d,
                    onTap: () => _openDetail(context, d),
                    footer: adminQuickActions(context, d),
                  ),
                ),
              if (requested.isNotEmpty) ...[
                const SectionHeader(title: 'Perlu Diproses'),
                ...requested.map(
                  (d) => DonationCard(
                    item: d,
                    onTap: () => _openDetail(context, d),
                    footer: adminQuickActions(context, d),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.06),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================= SEMUA DONASI =======================

class AdminDonationsScreen extends StatefulWidget {
  const AdminDonationsScreen({super.key});

  @override
  State<AdminDonationsScreen> createState() => _AdminDonationsScreenState();
}

class _AdminDonationsScreenState extends State<AdminDonationsScreen> {
  DonationStatus? _status;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final list = appState.donations.where((d) {
          final okStatus = _status == null || d.status == _status;
          final q = _query.toLowerCase();
          final okQuery = q.isEmpty ||
              d.title.toLowerCase().contains(q) ||
              d.donorName.toLowerCase().contains(q) ||
              (d.requesterName ?? '').toLowerCase().contains(q);
          return okStatus && okQuery;
        }).toList();

        final options = <DonationStatus?>[null, ...DonationStatus.values];

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('Kelola Donasi'),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 130),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari barang, penyumbang, penerima...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: options.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final s = options[i];
                    final active = s == _status;
                    final color = readable(s?.color ?? AppColors.primary);
                    final count = s == null
                        ? appState.donations.length
                        : appState.donationsWithStatus(s).length;
                    return GestureDetector(
                      onTap: () => setState(() => _status = s),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active ? color : Colors.white,
                          borderRadius: BorderRadius.circular(21),
                          border: Border.all(
                              color: active ? color : AppColors.border),
                        ),
                        child: Text(
                          '${s?.label ?? 'Semua'} ($count)',
                          style: TextStyle(
                            color: active ? Colors.white : AppColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Tidak ada donasi',
                  message: 'Coba ubah filter status atau kata kunci.',
                )
              else
                ...list.map(
                  (d) => DonationCard(
                    item: d,
                    onTap: () => _openDetail(context, d),
                    footer: adminQuickActions(context, d),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ======================= PENGGUNA =======================

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  UserRole? _role;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final admin = appState.currentUser;
        final list = appState.nonAdminUsers.where((u) {
          final okRole = _role == null || u.role == _role;
          final q = _query.toLowerCase();
          final okQuery = q.isEmpty ||
              u.name.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q) ||
              (u.organization ?? '').toLowerCase().contains(q);
          return okRole && okQuery;
        }).toList();

        Widget chip(String text, UserRole? role) {
          final active = role == _role;
          return GestureDetector(
            onTap: () => setState(() => _role = role),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(21),
                border: Border.all(
                    color: active ? AppColors.primary : AppColors.border),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: active ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('Pengguna'),
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 130),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama, email, komunitas...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Wrap(
                  spacing: 8,
                  children: [
                    chip('Semua', null),
                    chip('Penyumbang', UserRole.penyumbang),
                    chip('Penerima', UserRole.penerima),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                const EmptyState(
                  icon: Icons.person_search_rounded,
                  title: 'Pengguna tidak ditemukan',
                  message: 'Coba ubah filter atau kata kunci.',
                )
              else
                ...list.map((u) {
                  final isDonor = u.role == UserRole.penyumbang;
                  final count = isDonor
                      ? appState.donations
                          .where((d) => d.donorId == u.id)
                          .length
                      : appState.donations
                          .where((d) => d.requesterId == u.id)
                          .length;
                  return SoftCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.primary.withOpacity(0.12),
                          child: Text(
                            u.initials,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                u.organization ?? u.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                              Text(
                                u.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 13.5),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: [
                                  Pill(
                                    text: isDonor ? 'Penyumbang' : 'Penerima',
                                    color: isDonor
                                        ? AppColors.primary
                                        : AppColors.accent,
                                    icon: u.role.icon,
                                  ),
                                  Pill(
                                    text: isDonor
                                        ? '$count donasi'
                                        : '$count barang',
                                    color: AppColors.muted,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.whatsapp,
                          ),
                          onPressed: () => WhatsApp.chat(
                            context,
                            phone: u.phone,
                            message:
                                'Halo ${u.name}, ini admin Berbagi Kebaikan (${admin?.name ?? 'Admin'}).',
                          ),
                          icon: const Icon(Icons.chat_rounded,
                              color: Colors.white, size: 20),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

// ==================== screens/home_screen.dart ====================


class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onNavigate});

  /// Pindah tab di navbar bawah.
  final ValueChanged<int> onNavigate;

  static const _banners = [
    BannerData(
      tag: 'Gerakan Literasi',
      title: 'Satu Buku, Sejuta Mimpi',
      subtitle: 'Sumbangkan buku bacaanmu untuk taman baca di desa.',
      icon: Icons.menu_book_rounded,
      colors: [Color(0xFF4338A8), Color(0xFF5B50C6)],
    ),
    BannerData(
      tag: 'Kembali Sekolah',
      title: 'Lengkapi Alat Tulis Mereka',
      subtitle: 'Pensil, buku tulis & tas untuk anak-anak pesisir.',
      icon: Icons.edit_note_rounded,
      colors: [Color(0xFF2F46B0), Color(0xFF4960CC)],
    ),
    BannerData(
      tag: 'Peduli Sesama',
      title: 'Pakaian Layak untuk Semua',
      subtitle: 'Pakaian bekas layak pakai sangat berarti bagi mereka.',
      icon: Icons.checkroom_rounded,
      colors: [Color(0xFF8A3FB5), Color(0xFFA054CC)],
    ),
    BannerData(
      tag: 'Relawan',
      title: 'Terhubung dengan Komunitas',
      subtitle: 'Chat langsung via WhatsApp dengan organisasi relawan.',
      icon: Icons.diversity_3_rounded,
      colors: [Color(0xFFA02560), Color(0xFFB53A76)],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        if (user == null) return const SizedBox.shrink();
        final isDonor = appState.isDonor;
        final urgentNeeds =
            appState.openNeeds.where((n) => n.urgent).toList();
        final latest = appState.availableDonations.take(3).toList();

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: () async =>
                Future.delayed(const Duration(milliseconds: 600)),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                _Header(user: user),
                const SizedBox(height: 16),
                CarouselBanner(
                  items: _banners,
                  onTap: (i) => onNavigate(i == 3 ? 0 : 2),
                ),

                // ---------- Kategori ----------
                const SectionHeader(title: 'Kategori Barang'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      ItemCategory.buku,
                      ItemCategory.alatTulis,
                      ItemCategory.pakaian,
                      ItemCategory.mainan,
                    ]
                        .map((c) => Expanded(
                              child: _CategoryTile(
                                category: c,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AvailableItemsScreen(
                                      initialCategory: c,
                                      standalone: true,
                                    ),
                                  ),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),

                // ---------- Ajakan ----------
                const SizedBox(height: 20),
                _CallToAction(
                  isDonor: isDonor,
                  onPressed: () {
                    if (isDonor) {
                      onNavigate(1);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NeedFormScreen(),
                        ),
                      );
                    }
                  },
                ),

                // ---------- Kebutuhan mendesak ----------
                if (urgentNeeds.isNotEmpty) ...[
                  SectionHeader(
                    title: 'Kebutuhan Mendesak',
                    actionText: 'Lihat semua',
                    onAction: () => onNavigate(2),
                  ),
                  SizedBox(
                    height: 180,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: urgentNeeds.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => _UrgentCard(
                        need: urgentNeeds[i],
                        onTap: () => onNavigate(2),
                      ),
                    ),
                  ),
                ],

                // ---------- Komunitas ----------
                const SectionHeader(title: 'Komunitas & Organisasi Relawan'),
                ...appState.organizations.map(
                  (org) => OrganizationTile(
                    org: org,
                    onChat: () => WhatsApp.chat(
                      context,
                      phone: org.phone,
                      message:
                          'Halo ${org.name}, saya ${user.name} dari aplikasi Berbagi Kebaikan. '
                          '${isDonor ? 'Saya ingin menyumbangkan barang untuk komunitas Anda.' : 'Saya ingin bertanya tentang bantuan barang.'}',
                    ),
                  ),
                ),

                // ---------- Terbaru ----------
                SectionHeader(
                  title: 'Donasi Terbaru',
                  actionText: 'Lihat semua',
                  onAction: () {
                    if (isDonor) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const AvailableItemsScreen(standalone: true),
                        ),
                      );
                    } else {
                      onNavigate(1);
                    }
                  },
                ),
                if (latest.isEmpty)
                  const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Belum ada barang',
                    message: 'Barang donasi yang tersedia akan muncul di sini.',
                  )
                else
                  ...latest.map(
                    (item) => DonationCard(
                      item: item,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ItemDetailScreen(item: item),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, top + 18, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selamat datang,',
                      style: TextStyle(color: AppColors.muted, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.firstName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 26,
                        height: 1.1,
                        letterSpacing: -0.6,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              _RoundIcon(
                icon: Icons.support_agent_rounded,
                tooltip: 'Hubungi Admin',
                onTap: () => WhatsApp.chat(
                  context,
                  phone: AppState.adminPhone,
                  message:
                      'Halo Admin Berbagi Kebaikan, saya ${user.name}. Saya ingin bertanya...',
                ),
              ),
              const SizedBox(width: 10),
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primary,
                child: Text(
                  user.initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _stat('${appState.availableDonations.length}', 'Barang tersedia'),
                  const VerticalDivider(width: 1, color: AppColors.border),
                  _stat('${appState.openNeeds.length}', 'Kebutuhan aktif'),
                  const VerticalDivider(width: 1, color: AppColors.border),
                  _stat('${appState.organizations.length}', 'Komunitas'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 22,
                letterSpacing: -0.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
            ),
          ],
        ),
      );
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressScale(
        onTap: onTap,
        scale: 0.9,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.onTap});

  final ItemCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      scale: 0.92,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 6),
            height: 64,
            decoration: BoxDecoration(
              color: category.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Icon(
                category.icon,
                color: readable(category.color),
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            category.label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _CallToAction extends StatelessWidget {
  const _CallToAction({required this.isDonor, required this.onPressed});

  final bool isDonor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              isDonor ? Icons.card_giftcard_rounded : Icons.campaign_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDonor ? 'Punya barang layak pakai?' : 'Butuh bantuan barang?',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isDonor
                      ? 'Sumbangkan sekarang, cuma 1 menit.'
                      : 'Ajukan kebutuhan komunitasmu.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
                ),
              ],
            ),
          ),
          IconButton.filled(
            onPressed: onPressed,
            style: IconButton.styleFrom(backgroundColor: AppColors.primary),
            icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _UrgentCard extends StatelessWidget {
  const _UrgentCard({required this.need, required this.onTap});

  final NeedRequest need;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 260,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.danger.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryAvatar(category: need.category, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    need.organization,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              need.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const Spacer(),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: need.progress,
                minHeight: 7,
                backgroundColor: AppColors.border,
                valueColor: const AlwaysStoppedAnimation(AppColors.danger),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${need.fulfilled}/${need.quantity} terkumpul',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== screens/available_items_screen.dart ====================


/// Katalog barang donasi yang masih tersedia.
class AvailableItemsScreen extends StatefulWidget {
  const AvailableItemsScreen({
    super.key,
    this.initialCategory,
    this.standalone = false,
  });

  final ItemCategory? initialCategory;

  /// true jika dibuka lewat Navigator.push (bukan tab navbar).
  final bool standalone;

  @override
  State<AvailableItemsScreen> createState() => _AvailableItemsScreenState();
}

class _AvailableItemsScreenState extends State<AvailableItemsScreen> {
  late ItemCategory? _category = widget.initialCategory;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Barang Tersedia'),
        automaticallyImplyLeading: widget.standalone,
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final items = appState.availableDonations.where((d) {
            final matchCat = _category == null || d.category == _category;
            final q = _query.toLowerCase();
            final matchQuery = q.isEmpty ||
                d.title.toLowerCase().contains(q) ||
                d.description.toLowerCase().contains(q);
            return matchCat && matchQuery;
          }).toList();

          return ListView(
            padding: EdgeInsets.only(bottom: widget.standalone ? 30 : 120),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Cari buku, seragam, pensil...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              CategoryFilterBar(
                selected: _category,
                onChanged: (c) => setState(() => _category = c),
              ),
              const SizedBox(height: 10),
              if (items.isEmpty)
                const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Barang tidak ditemukan',
                  message: 'Coba kategori lain atau ubah kata kunci pencarian.',
                )
              else
                ...items.map(
                  (item) => DonationCard(
                    item: item,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ItemDetailScreen(item: item),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ==================== screens/item_detail_screen.dart ====================


class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.item});

  final DonationItem item;

  Future<void> _request(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Ajukan Barang?',
      message:
          'Anda akan mengajukan "${item.title}". Penyumbang akan menerima permintaan Anda.',
      confirmText: 'Ajukan',
      icon: Icons.front_hand_rounded,
    );
    if (!ok || !context.mounted) return;
    appState.requestDonation(item);
    final user = appState.currentUser!;
    showSnack(context, 'Permintaan terkirim! Hubungi penyumbang via WhatsApp.');
    WhatsApp.chat(
      context,
      phone: item.donorPhone,
      message: 'Halo ${item.donorName}, saya ${user.name}'
          '${user.organization != null ? ' dari ${user.organization}' : ''}. '
          'Saya sudah mengajukan barang "${item.title}" (${item.quantity} pcs) '
          'di aplikasi Berbagi Kebaikan. Kapan barang bisa ${item.delivery == DeliveryMethod.dijemput ? 'saya jemput' : 'diantar'}? Terima kasih',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        if (user == null) return const SizedBox.shrink();
        final isAdmin = user.role == UserRole.admin;
        final isOwner = item.donorId == user.id;
        final isRequester = item.requesterId == user.id;
        final color = readable(item.category.color);

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 170,
                pinned: true,
                backgroundColor: color,
                foregroundColor: Colors.white,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color, color.withOpacity(0.65)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -40,
                          top: -20,
                          child: Icon(
                            item.category.icon,
                            size: 220,
                            color: Colors.white.withOpacity(0.15),
                          ),
                        ),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(item.category.icon, size: 48, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Pill(
                            text: item.category.label,
                            color: color,
                            icon: item.category.icon,
                          ),
                          Pill(
                            text: item.condition.label,
                            color: AppColors.muted,
                          ),
                          StatusBadge(status: item.status, label: item.statusText),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.description.isEmpty
                            ? 'Tidak ada deskripsi.'
                            : item.description,
                        style: const TextStyle(
                          color: AppColors.muted,
                          height: 1.5,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _InfoGrid(item: item),
                      const SizedBox(height: 18),
                      _PersonCard(
                        title: 'Penyumbang',
                        name: item.donorName,
                        icon: Icons.volunteer_activism_rounded,
                        onChat: isOwner
                            ? null
                            : () => WhatsApp.chat(
                                  context,
                                  phone: item.donorPhone,
                                  message:
                                      'Halo ${item.donorName}, saya ${user.name}. '
                                      'Saya tertarik dengan barang "${item.title}" di aplikasi Berbagi Kebaikan.',
                                ),
                      ),
                      if (item.requesterName != null) ...[
                        const SizedBox(height: 10),
                        _PersonCard(
                          title: 'Diajukan oleh',
                          name: item.requesterName!,
                          icon: Icons.diversity_3_rounded,
                          onChat: (isOwner || isAdmin) && item.requesterPhone != null
                              ? () => WhatsApp.chat(
                                    context,
                                    phone: item.requesterPhone!,
                                    message:
                                        isAdmin
                                            ? 'Halo ${item.requesterName}, saya ${user.name} (Admin Berbagi Kebaikan) terkait barang "${item.title}".'
                                            : 'Halo ${item.requesterName}, saya ${user.name}, penyumbang "${item.title}". '
                                                'Mari atur waktu penyerahan barangnya',
                                  )
                              : null,
                        ),
                      ],
                      if (item.status == DonationStatus.diproses ||
                          item.status == DonationStatus.sampai) ...[
                        const SizedBox(height: 14),
                        _StatusHint(item: item),
                      ],
                      if (item.hasProof) ...[
                        const SizedBox(height: 14),
                        ProofCard(item: item),
                      ],
                      const SizedBox(height: 14),
                      TrackingTimeline(item: item),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildActions(
            context,
            isOwner: isOwner,
            isRequester: isRequester,
            isAdmin: isAdmin,
          ),
        );
      },
    );
  }

  Widget? _buildActions(
    BuildContext context, {
    required bool isOwner,
    required bool isRequester,
    required bool isAdmin,
  }) {
    Widget? child;

    Widget arrivedButton() => ElevatedButton.icon(
          onPressed: () => showArrivalSheet(context, item),
          icon: const Icon(Icons.inventory_rounded),
          label: const Text('Pesanan Telah Sampai (Unggah Foto)'),
        );

    Future<void> deleteItem() async {
      final ok = await confirmDialog(
        context,
        title: 'Hapus Donasi?',
        message: 'Donasi ini akan dihapus dari daftar.',
        confirmText: 'Hapus',
        icon: Icons.delete_outline_rounded,
        color: AppColors.danger,
      );
      if (ok && context.mounted) {
        showSnack(context, 'Donasi dihapus');
        Navigator.pop(context);
        appState.deleteDonation(item);
      }
    }

    if (isAdmin) {
      final quick = adminQuickActions(context, item);
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (quick != null) quick,
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: deleteItem,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Hapus Donasi'),
          ),
        ],
      );
    } else if (isOwner) {
      switch (item.status) {
        case DonationStatus.tersedia:
          child = OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: deleteItem,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Hapus Donasi'),
          );
        case DonationStatus.diajukan:
          child = ElevatedButton.icon(
            onPressed: () {
              appState.startProcess(item);
              showSnack(context, 'Diproses: ${item.delivery.processLabel}');
            },
            icon: Icon(item.delivery.icon),
            label: Text(item.delivery.startAction),
          );
        case DonationStatus.diproses:
          child = arrivedButton();
        default:
          child = null;
      }
    } else if (appState.isRecipient && item.status == DonationStatus.tersedia) {
      child = Row(
        children: [
          WhatsAppButton(
            label: 'Chat',
            onPressed: () => WhatsApp.chat(
              context,
              phone: item.donorPhone,
              message: 'Halo ${item.donorName}, saya tertarik dengan barang '
                  '"${item.title}" di aplikasi Berbagi Kebaikan.',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => _request(context),
              icon: const Icon(Icons.front_hand_rounded),
              label: const Text('Ajukan Barang Ini'),
            ),
          ),
        ],
      );
    } else if (isRequester && item.status == DonationStatus.diproses) {
      child = arrivedButton();
    }

    if (child == null) return null;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// Penjelasan singkat sesuai proses penyerahan & status.
class _StatusHint extends StatelessWidget {
  const _StatusHint({required this.item});

  final DonationItem item;

  @override
  Widget build(BuildContext context) {
    final bool arrived = item.status == DonationStatus.sampai;
    final String title = arrived
        ? 'Pesanan telah sampai'
        : item.delivery.processLabel;
    final String body = arrived
        ? 'Dokumentasi sudah diunggah dan menunggu verifikasi admin.'
        : item.delivery == DeliveryMethod.antarSendiri
            ? 'Penyumbang sedang mengantar barang ke lokasi penerima. Setelah barang diterima, konfirmasi "Pesanan Telah Sampai" dengan foto dokumentasi.'
            : 'Barang sudah siap. Penerima mengambil / menjemput barang ke lokasi penyumbang, lalu konfirmasi "Pesanan Telah Sampai" dengan foto dokumentasi.';
    final color = item.status.color;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(arrived ? Icons.inventory_rounded : item.delivery.icon,
              color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: readable(color, min: 5.0))),
                const SizedBox(height: 2),
                Text(body,
                    style: const TextStyle(fontSize: 13.5, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.item});

  final DonationItem item;

  @override
  Widget build(BuildContext context) {
    final infos = [
      (Icons.inventory_2_rounded, 'Jumlah', '${item.quantity} pcs'),
      (item.delivery.icon, 'Pengiriman', item.delivery.label),
      (Icons.place_rounded, 'Lokasi', item.location),
      (Icons.schedule_rounded, 'Diposting', timeAgo(item.createdAt)),
      if (item.targetOrganization != null)
        (Icons.flag_rounded, 'Tujuan', item.targetOrganization!),
    ];
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: infos
            .map(
              (info) => ListTile(
                dense: true,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(info.$1, color: AppColors.primary, size: 20),
                ),
                title: Text(
                  info.$2,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                subtitle: Text(
                  info.$3,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.title,
    required this.name,
    required this.icon,
    this.onChat,
  });

  final String title;
  final String name;
  final IconData icon;
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary.withOpacity(0.12),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          if (onChat != null)
            WhatsAppButton(onPressed: onChat!, compact: true),
        ],
      ),
    );
  }
}

// ==================== screens/donation_form_screen.dart ====================


/// Form penyumbangan barang.
/// - Dipakai sebagai tab "Donasi" (penyumbang)
/// - Atau dibuka dari kartu kebutuhan dengan [forNeed]
class DonationFormScreen extends StatefulWidget {
  const DonationFormScreen({super.key, this.forNeed});

  final NeedRequest? forNeed;

  @override
  State<DonationFormScreen> createState() => _DonationFormScreenState();
}

class _DonationFormScreenState extends State<DonationFormScreen> {
  static const _general = 'Umum (siapa saja yang membutuhkan)';

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _location = TextEditingController();

  ItemCategory _category = ItemCategory.buku;
  ItemCondition _condition = ItemCondition.layakPakai;
  DeliveryMethod _delivery = DeliveryMethod.antarSendiri;
  int _quantity = 1;
  String _target = _general;
  bool _agree = false;

  bool get _isStandalone => widget.forNeed != null;

  @override
  void initState() {
    super.initState();
    _location.text = appState.currentUser?.address ?? '';
    final need = widget.forNeed;
    if (need != null) {
      _category = need.category;
      _title.text = need.title;
      _target = need.organization;
      final remaining = need.quantity - need.fulfilled;
      _quantity = remaining > 0 ? remaining : 1;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _location.dispose();
    super.dispose();
  }

  List<String> get _targets {
    final list = [_general, ...appState.organizations.map((o) => o.name)];
    if (!list.contains(_target)) list.add(_target);
    return list;
  }

  void _reset() {
    _formKey.currentState?.reset();
    _title.clear();
    _desc.clear();
    setState(() {
      _category = ItemCategory.buku;
      _condition = ItemCondition.layakPakai;
      _delivery = DeliveryMethod.antarSendiri;
      _quantity = 1;
      _target = _general;
      _agree = false;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agree) {
      showSnack(context, 'Centang pernyataan kelayakan barang terlebih dahulu',
          error: true);
      return;
    }

    final item = appState.addDonation(
      title: _title.text,
      category: _category,
      quantity: _quantity,
      condition: _condition,
      description: _desc.text,
      location: _location.text,
      delivery: _delivery,
      targetOrganization: _target == _general ? null : _target,
      forNeed: widget.forNeed,
    );

    // Cari nomor WA tujuan (kebutuhan / organisasi)
    String? phone = widget.forNeed?.requesterPhone;
    if (phone == null && _target != _general) {
      for (final o in appState.organizations) {
        if (o.name == _target) phone = o.phone;
      }
    }

    await _showSuccess(item, phone);
    if (!mounted) return;
    if (_isStandalone) {
      Navigator.pop(context);
    } else {
      _reset();
    }
  }

  Future<void> _showSuccess(DonationItem item, String? phone) {
    final user = appState.currentUser!;
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, size: 44, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text(
                'Terima kasih, Orang Baik!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                '"${item.title}" berhasil didaftarkan sebagai donasi.'
                '${phone != null ? '\nHubungi penerima untuk mengatur penyerahan.' : '\nPenerima akan menghubungi Anda via WhatsApp.'}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 22),
              if (phone != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: WhatsAppButton(
                    label: 'Chat Penerima via WhatsApp',
                    onPressed: () {
                      Navigator.pop(ctx);
                      WhatsApp.chat(
                        context,
                        phone: phone,
                        message:
                            'Halo, saya ${user.name} dari aplikasi Berbagi Kebaikan. '
                            'Saya ingin menyumbangkan "${item.title}" sebanyak ${item.quantity} pcs '
                            '(${item.condition.label}). Barang akan ${item.delivery == DeliveryMethod.antarSendiri ? 'saya antar' : 'bisa dijemput'} '
                            'di ${item.location}. Terima kasih',
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Selesai'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final need = widget.forNeed;
    return Scaffold(
      appBar: AppBar(
        title: Text(need != null ? 'Bantu Kebutuhan' : 'Sumbangkan Barang'),
        automaticallyImplyLeading: _isStandalone,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 4, 20, _isStandalone ? 30 : 130),
          children: [
            if (need != null) _NeedBanner(need: need) else const _Intro(),
            const SizedBox(height: 20),
            _label('Kategori Barang'),
            CategorySelector(
              selected: _category,
              onChanged: (c) => setState(() => _category = c),
            ),
            const SizedBox(height: 18),
            _label('Detail Barang'),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nama barang',
                hintText: 'Contoh: Buku cerita anak, seragam SD',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nama barang wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            QuantityStepper(
              value: _quantity,
              onChanged: (v) => setState(() => _quantity = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (ukuran, judul buku, dll.)',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 44),
                  child: Icon(Icons.notes_rounded),
                ),
              ),
            ),
            const SizedBox(height: 18),
            _label('Kondisi Barang'),
            Row(
              children: ItemCondition.values.map((c) {
                final active = c == _condition;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _condition = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Text(
                        c.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: active ? Colors.white : AppColors.text,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            _label('Cara Penyerahan'),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final d in DeliveryMethod.values) ...[
                    if (d != DeliveryMethod.values.first)
                      const SizedBox(width: 10),
                    Expanded(
                      child: _DeliveryOption(
                        method: d,
                        active: d == _delivery,
                        onTap: () => setState(() => _delivery = d),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _location,
              decoration: const InputDecoration(
                labelText: 'Lokasi barang',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Lokasi wajib diisi' : null,
            ),
            const SizedBox(height: 18),
            _label('Tujuan Donasi'),
            DropdownButtonFormField<String>(
              value: _target,
              isExpanded: true,
              borderRadius: BorderRadius.circular(16),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: _targets
                  .map((t) => DropdownMenuItem(
                        value: t,
                        child: Text(t, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: need != null
                  ? null
                  : (v) => setState(() => _target = v ?? _general),
            ),
            const SizedBox(height: 14),
            CheckboxListTile(
              value: _agree,
              onChanged: (v) => setState(() => _agree = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.primary,
              title: const Text(
                'Saya menyatakan barang dalam kondisi bersih, layak pakai, dan tidak rusak.',
                style: TextStyle(fontSize: 14),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.volunteer_activism_rounded),
              label: const Text('Sumbangkan Sekarang'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
      );
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        children: [
          Icon(Icons.card_giftcard_rounded, color: AppColors.primary, size: 30),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Isi data barang, lalu penerima akan menghubungimu via WhatsApp.',
              style: TextStyle(fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeedBanner extends StatelessWidget {
  const _NeedBanner({required this.need});

  final NeedRequest need;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: need.category.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: need.category.color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          CategoryAvatar(category: need.category, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Anda membantu kebutuhan:',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                Text(
                  need.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  '${need.organization} • sisa ${need.quantity - need.fulfilled}',
                  style: TextStyle(
                    fontSize: 13,
                    color: readable(need.category.color),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


/// Pilihan cara penyerahan: dua kartu dengan ukuran & susunan sama persis.
class _DeliveryOption extends StatelessWidget {
  const _DeliveryOption({
    required this.method,
    required this.active,
    required this.onTap,
  });

  final DeliveryMethod method;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      scale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.border,
            width: active ? 1.6 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.bg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                method.icon,
                size: 24,
                color: active ? Colors.white : AppColors.muted,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              method.shortLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: active ? AppColors.primary : AppColors.text,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              method.hint,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(
                fontSize: 13,
                height: 1.3,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== screens/needs_screen.dart ====================


/// Daftar kebutuhan barang dari komunitas / penerima.
class NeedsScreen extends StatefulWidget {
  const NeedsScreen({super.key});

  @override
  State<NeedsScreen> createState() => _NeedsScreenState();
}

class _NeedsScreenState extends State<NeedsScreen> {
  ItemCategory? _category;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        if (user == null) return const SizedBox.shrink();
        final isDonor = appState.isDonor;

        final list = appState.needs
            .where((n) => _category == null || n.category == _category)
            .toList()
          ..sort((a, b) {
            // Belum terpenuhi & mendesak tampil di atas
            if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
            if (a.urgent != b.urgent) return a.urgent ? -1 : 1;
            return b.createdAt.compareTo(a.createdAt);
          });

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: const Text('Kebutuhan Barang'),
          ),
          floatingActionButton: isDonor
              ? null
              : Padding(
                  padding: const EdgeInsets.only(bottom: 90),
                  child: FloatingActionButton.extended(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const NeedFormScreen()),
                    ),
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(
                      'Ajukan Kebutuhan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 170),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Text(
                  isDonor
                      ? 'Pilih kebutuhan yang ingin kamu bantu, lalu sumbangkan barangmu.'
                      : 'Ajukan barang yang dibutuhkan komunitasmu agar penyumbang bisa membantu.',
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ),
              CategoryFilterBar(
                selected: _category,
                onChanged: (c) => setState(() => _category = c),
              ),
              const SizedBox(height: 8),
              if (list.isEmpty)
                const EmptyState(
                  icon: Icons.campaign_outlined,
                  title: 'Belum ada kebutuhan',
                  message: 'Kebutuhan dari komunitas akan muncul di sini.',
                )
              else
                ...list.map((need) {
                  final isMine = need.requesterId == user.id;
                  return NeedCard(
                    need: need,
                    actions: _actions(context, need, isMine, isDonor, user),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget? _actions(
    BuildContext context,
    NeedRequest need,
    bool isMine,
    bool isDonor,
    AppUser user,
  ) {
    if (isMine) {
      return Row(
        children: [
          const Pill(
            text: 'Kebutuhan Anda',
            color: AppColors.primary,
            icon: Icons.person_rounded,
          ),
          const Spacer(),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: 'Hapus Kebutuhan?',
                message: 'Permintaan "${need.title}" akan dihapus.',
                confirmText: 'Hapus',
                icon: Icons.delete_outline_rounded,
                color: AppColors.danger,
              );
              if (ok) appState.deleteNeed(need);
            },
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Hapus'),
          ),
        ],
      );
    }

    final chat = WhatsAppButton(
      compact: true,
      label: 'Chat',
      onPressed: () => WhatsApp.chat(
        context,
        phone: need.requesterPhone,
        message: 'Halo ${need.organization}, saya ${user.name} dari aplikasi '
            'Berbagi Kebaikan. Saya melihat kebutuhan "${need.title}". '
            '${isDonor ? 'Saya ingin membantu.' : 'Boleh berdiskusi?'}',
      ),
    );

    if (!isDonor || need.isDone) return Row(children: [chat]);

    return Row(
      children: [
        chat,
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DonationFormScreen(forNeed: need),
                ),
              ),
              icon: const Icon(Icons.volunteer_activism_rounded, size: 18),
              label: const Text('Sumbang', style: TextStyle(fontSize: 14)),
            ),
          ),
        ),
      ],
    );
  }
}

// ==================== screens/need_form_screen.dart ====================


/// Form pengajuan kebutuhan barang (untuk penerima / komunitas).
class NeedFormScreen extends StatefulWidget {
  const NeedFormScreen({super.key});

  @override
  State<NeedFormScreen> createState() => _NeedFormScreenState();
}

class _NeedFormScreenState extends State<NeedFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _reason = TextEditingController();
  final _location = TextEditingController(
    text: appState.currentUser?.address ?? '',
  );
  ItemCategory _category = ItemCategory.buku;
  int _quantity = 10;
  bool _urgent = false;

  @override
  void dispose() {
    _title.dispose();
    _reason.dispose();
    _location.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    appState.addNeed(
      title: _title.text,
      category: _category,
      quantity: _quantity,
      reason: _reason.text,
      location: _location.text,
      urgent: _urgent,
    );
    showSnack(context, 'Kebutuhan berhasil diajukan!');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final user = appState.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Kebutuhan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.groups_rounded, color: AppColors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Diajukan atas nama: ${user?.organization ?? user?.name ?? '-'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Kategori',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 10),
            CategorySelector(
              selected: _category,
              onChanged: (c) => setState(() => _category = c),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Barang yang dibutuhkan',
                hintText: 'Contoh: Buku tulis untuk 30 siswa',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            QuantityStepper(
              value: _quantity,
              onChanged: (v) => setState(() => _quantity = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reason,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Alasan / cerita kebutuhan',
                alignLabelWithHint: true,
              ),
              validator: (v) => (v == null || v.trim().length < 10)
                  ? 'Ceritakan minimal 10 karakter'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _location,
              decoration: const InputDecoration(
                labelText: 'Lokasi penerimaan',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: SwitchListTile(
                value: _urgent,
                onChanged: (v) => setState(() => _urgent = v),
                activeColor: AppColors.danger,
                secondary: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.danger,
                ),
                title: const Text(
                  'Tandai Mendesak',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Contoh: bencana atau kebutuhan sekolah minggu ini',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.send_rounded),
              label: const Text('Kirim Pengajuan'),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== screens/history_screen.dart ====================


/// Riwayat aktivitas: berbeda untuk penyumbang & penerima.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        if (user == null) return const SizedBox.shrink();
        final isDonor = appState.isDonor;

        final tabs = isDonor
            ? const ['Donasi Saya', 'Permintaan Masuk']
            : const ['Barang Diajukan', 'Kebutuhan Saya'];

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              title: const Text('Riwayat'),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(58),
                child: Container(
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TabBar(
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.muted,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                    tabs: tabs.map((t) => Tab(height: 40, text: t)).toList(),
                  ),
                ),
              ),
            ),
            body: TabBarView(
              children: isDonor
                  ? [
                      _myDonations(context),
                      _incoming(context, user),
                    ]
                  : [
                      _requested(context, user),
                      _myNeeds(context),
                    ],
            ),
          ),
        );
      },
    );
  }

  void _openDetail(BuildContext context, DonationItem item) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ItemDetailScreen(item: item)),
      );

  // ---------------- PENYUMBANG ----------------

  Widget _myDonations(BuildContext context) {
    final list = appState.myDonations;
    if (list.isEmpty) {
      return const _Empty(
        icon: Icons.volunteer_activism_outlined,
        title: 'Belum ada donasi',
        message: 'Yuk mulai berbagi lewat menu Donasi di bawah.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 120),
      children: [
        _Summary(items: list),
        ...list.map(
          (d) => DonationCard(item: d, onTap: () => _openDetail(context, d)),
        ),
      ],
    );
  }

  Widget _incoming(BuildContext context, AppUser user) {
    final list = appState.incomingRequests;
    if (list.isEmpty) {
      return const _Empty(
        icon: Icons.inbox_outlined,
        title: 'Belum ada permintaan',
        message: 'Permintaan dari penerima untuk barangmu akan muncul di sini.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 120),
      children: list.map((d) {
        return DonationCard(
          item: d,
          onTap: () => _openDetail(context, d),
          footer: Row(
            children: [
              const Icon(Icons.diversity_3_rounded,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  d.requesterName ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (d.requesterPhone != null)
                WhatsAppButton(
                  compact: true,
                  label: 'Chat',
                  onPressed: () => WhatsApp.chat(
                    context,
                    phone: d.requesterPhone!,
                    message:
                        'Halo ${d.requesterName}, saya ${user.name}, penyumbang "${d.title}" '
                        'di aplikasi Berbagi Kebaikan. Mari atur waktu penyerahan barangnya',
                  ),
                ),
              if (d.status == DonationStatus.diajukan) ...[
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: d.delivery.startAction,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  onPressed: () {
                    appState.startProcess(d);
                    showSnack(context, 'Diproses: ${d.delivery.processLabel}');
                  },
                  icon: Icon(d.delivery.icon, color: Colors.white, size: 20),
                ),
              ],
              if (d.status == DonationStatus.diproses) ...[
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Pesanan telah sampai',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  onPressed: () => showArrivalSheet(context, d),
                  icon: const Icon(Icons.inventory_rounded,
                      color: Colors.white, size: 20),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  // ---------------- PENERIMA ----------------

  Widget _requested(BuildContext context, AppUser user) {
    final list = appState.myRequestedItems;
    if (list.isEmpty) {
      return const _Empty(
        icon: Icons.inventory_2_outlined,
        title: 'Belum mengajukan barang',
        message: 'Cari barang yang kamu butuhkan di menu Barang.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 120),
      children: list.map((d) {
        return DonationCard(
          item: d,
          onTap: () => _openDetail(context, d),
          footer: Row(
            children: [
              WhatsAppButton(
                compact: true,
                label: 'Chat Penyumbang',
                onPressed: () => WhatsApp.chat(
                  context,
                  phone: d.donorPhone,
                  message:
                      'Halo ${d.donorName}, saya ${user.organization ?? user.name}. '
                      'Saya ingin menanyakan barang "${d.title}" yang saya ajukan.',
                ),
              ),
              const Spacer(),
              if (d.status == DonationStatus.diajukan)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: () async {
                    final ok = await confirmDialog(
                      context,
                      title: 'Batalkan Pengajuan?',
                      message: 'Barang akan kembali tersedia untuk orang lain.',
                      confirmText: 'Batalkan',
                      icon: Icons.undo_rounded,
                      color: AppColors.danger,
                    );
                    if (ok) appState.cancelRequest(d);
                  },
                  child: const Text('Batalkan'),
                ),
              if (d.status == DonationStatus.diproses)
                TextButton.icon(
                  onPressed: () => showArrivalSheet(context, d),
                  icon: const Icon(Icons.inventory_rounded, size: 18),
                  label: const Text('Telah Sampai'),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _myNeeds(BuildContext context) {
    final list = appState.myNeeds;
    if (list.isEmpty) {
      return const _Empty(
        icon: Icons.campaign_outlined,
        title: 'Belum ada kebutuhan',
        message: 'Ajukan kebutuhan komunitasmu lewat menu Butuh.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 120),
      children: list.map((n) => NeedCard(need: n)).toList(),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.items});

  final List<DonationItem> items;

  @override
  Widget build(BuildContext context) {
    final total = items.fold<int>(0, (sum, d) => sum + d.quantity);
    final done = items.where((d) => d.status == DonationStatus.selesai).length;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          _cell('${items.length}', 'Donasi'),
          _divider(),
          _cell('$total', 'Barang'),
          _divider(),
          _cell('$done', 'Tersalurkan'),
        ],
      ),
    );
  }

  Widget _cell(String v, String l) => Expanded(
        child: Column(
          children: [
            Text(
              v,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(l, style: const TextStyle(color: Color(0xFFEDE9FF), fontSize: 13)),
          ],
        ),
      );

  Widget _divider() => Container(width: 1, height: 34, color: Colors.white24);
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [EmptyState(icon: icon, title: title, message: message)],
    );
  }
}

// ==================== screens/profile_screen.dart ====================


class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        if (user == null) return const SizedBox.shrink();
        final isDonor = appState.isDonor;
        final top = MediaQuery.of(context).padding.top;

        final isAdmin = appState.isAdmin;
        final stat1 = isAdmin
            ? appState.donations.length
            : isDonor
                ? appState.myDonations.length
                : appState.myRequestedItems.length;
        final stat2 = isAdmin
            ? appState.completedCount
            : isDonor
                ? appState.myDonations
                    .where((d) => d.status == DonationStatus.selesai)
                    .length
                : appState.myNeeds.length;
        final label1 = isAdmin
            ? 'Total Donasi'
            : isDonor
                ? 'Total Donasi'
                : 'Barang Diajukan';
        final label2 = isAdmin
            ? 'Terverifikasi'
            : isDonor
                ? 'Tersalurkan'
                : 'Kebutuhan Saya';

        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.only(bottom: 120),
            children: [
              // ---------- Header ----------
              Container(
                padding: EdgeInsets.fromLTRB(20, top + 14, 20, 20),
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(28)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white54, width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white,
                        child: Text(
                          user.initials,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (user.organization != null)
                      Text(
                        user.organization!,
                        style: const TextStyle(color: Color(0xFFEDE9FF)),
                      ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(user.role.icon, size: 16, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            user.role.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _stat('$stat1', label1),
                        const SizedBox(width: 12),
                        _stat('$stat2', label2),
                      ],
                    ),
                  ],
                ),
              ),

              // ---------- Info ----------
              _section('Informasi Akun', [
                _info(Icons.mail_outline_rounded, 'Email', user.email),
                _info(Icons.phone_android_rounded, 'WhatsApp', user.phone),
                _info(Icons.home_outlined, 'Alamat', user.address),
              ]),

              // ---------- Menu ----------
              _section('Pengaturan', [
                _menu(
                  Icons.accessibility_new_rounded,
                  'Aksesibilitas (ukuran teks, animasi)',
                  AppColors.primary,
                  () => showAccessibilitySheet(context),
                ),
                _menu(
                  Icons.edit_rounded,
                  'Edit Profil',
                  AppColors.primary,
                  () => _editProfile(context, user),
                ),
                _menu(
                  Icons.support_agent_rounded,
                  'Hubungi Admin (WhatsApp)',
                  AppColors.whatsapp,
                  () => WhatsApp.chat(
                    context,
                    phone: AppState.adminPhone,
                    message:
                        'Halo Admin Berbagi Kebaikan, saya ${user.name} (${user.email}). Saya butuh bantuan...',
                  ),
                ),
                _menu(
                  Icons.info_outline_rounded,
                  'Tentang Aplikasi',
                  const Color(0xFF3B82F6),
                  () => showAboutDialog(
                    context: context,
                    applicationName: 'Berbagi Kebaikan',
                    applicationVersion: '1.0.0',
                    applicationIcon: const Icon(
                      Icons.volunteer_activism_rounded,
                      color: AppColors.primary,
                      size: 40,
                    ),
                    children: const [
                      Text(
                        'Aplikasi penyaluran donasi barang — buku bacaan, alat tulis, '
                        'pakaian layak pakai, dan lainnya — kepada komunitas, '
                        'organisasi relawan, dan masyarakat yang membutuhkan.',
                      ),
                    ],
                  ),
                ),
                _menu(
                  Icons.logout_rounded,
                  'Keluar',
                  AppColors.danger,
                  () async {
                    final ok = await confirmDialog(
                      context,
                      title: 'Keluar?',
                      message: 'Anda yakin ingin keluar dari akun ini?',
                      confirmText: 'Keluar',
                      icon: Icons.logout_rounded,
                      color: AppColors.danger,
                    );
                    if (ok) appState.logout();
                  },
                ),
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.16),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: Color(0xFFEDE9FF), fontSize: 13),
              ),
            ],
          ),
        ),
      );

  Widget _section(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(children: children),
            ),
          ],
        ),
      );

  Widget _info(IconData icon, String label, String value) => ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(
            fontSize: 14.5,
            color: AppColors.text,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  Widget _menu(IconData icon, String label, Color color, VoidCallback onTap) =>
      ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      );

  void _editProfile(BuildContext context, AppUser user) {
    final name = TextEditingController(text: user.name);
    final phone = TextEditingController(text: user.phone);
    final address = TextEditingController(text: user.address);
    final org = TextEditingController(text: user.organization ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Edit Profil',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              if (user.role == UserRole.penerima) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: org,
                  decoration: const InputDecoration(
                    labelText: 'Komunitas / Organisasi',
                    prefixIcon: Icon(Icons.groups_rounded),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor WhatsApp',
                  prefixIcon: Icon(Icons.phone_android_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: address,
                decoration: const InputDecoration(
                  labelText: 'Alamat',
                  prefixIcon: Icon(Icons.home_outlined),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (name.text.trim().isEmpty || phone.text.trim().isEmpty) {
                    showSnack(ctx, 'Nama dan WhatsApp wajib diisi',
                        error: true);
                    return;
                  }
                  appState.updateProfile(
                    name: name.text,
                    phone: phone.text,
                    address: address.text,
                    organization: user.role == UserRole.penerima
                        ? org.text
                        : null,
                  );
                  Navigator.pop(ctx);
                  showSnack(context, 'Profil berhasil diperbarui');
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}