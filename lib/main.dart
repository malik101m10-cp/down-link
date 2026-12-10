import 'dart:convert';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'secure_storage.dart';
import 'payWidget.dart';

String gLastSentCode = '';
String contentType = 'video';
List<String> lastPhotos = [];

class Platinum {
  static const darkBg = Color(0xFF0B0B0C);
  static const darkCard = Color(0xFF1C1C1E);
  static const silver = Color(0xFFC0C0C0);
  static ThemeData dark() => ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: darkBg, useMaterial3: true);
  static ThemeData light() => ThemeData(brightness: Brightness.light, scaffoldBackgroundColor: const Color(0xFFF5F5F7), useMaterial3: true);
  static Color card(bool d) => d ? darkCard : Colors.white;
  static Color text(bool d) => d ? Colors.white : const Color(0xFF0B0B0C);
  static Color sub(bool d) => d ? const Color(0xFFAEAEB2) : const Color(0xFF6E6E73);
  static Color input(bool d) => d ? darkCard : const Color(0xFFE8E8ED);
  static Color border(bool d) => d ? Colors.white.withOpacity(.12) : Colors.black.withOpacity(.08);
}

class PaymentService {
  static String invite(String n) {
    var c = n.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    if (c.length > 6) c = c.substring(0, 6);
    return 'DL-$c-${DateTime.now().millisecondsSinceEpoch % 10000}';
  }
}

class OtpService {
  static int a = 0;
  static DateTime? b;
  static DateTime? l;
  static String t = '';
  static bool get isBlocked => b != null && DateTime.now().isBefore(b!);
  static bool canSend() {
    if (isBlocked) return false;
    if (l != null && DateTime.now().difference(l!).inSeconds < 60) return false;
    return true;
  }
  static String sendTest(String p) {
    t = (100000 + (DateTime.now().millisecondsSinceEpoch % 900000)).toString();
    l = DateTime.now();
    a = 0;
    return t;
  }
  static bool verifyTest(String i) {
    if (isBlocked) return false;
    if (i == t && t.isNotEmpty) { a = 0; return true; }
    a++;
    if (a >= 3) b = DateTime.now().add(const Duration(hours: 1));
    return false;
  }
}

class ExpiryFmt extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(o, n) {
    var d = n.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length > 4) d = d.substring(0, 4);
    var f = d;
    if (d.length >= 3) f = '${d.substring(0, 2)}/${d.substring(2)}';
    return TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
  }
}

class CardFmt extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(o, n) {
    var d = n.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length > 16) d = d.substring(0, 16);
    var f = '';
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && i % 4 == 0) f += ' ';
      f += d[i];
    }
    return TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
  }
}

void main() { runApp(const DownLinkApp()); }

List<Map<String, String>> libraryItems = [];
List<Map<String, String>> accounts = [];
bool isPremium = false;
bool hasTrial = false;
DateTime? trialEnd;
DateTime? subEnd;
String savedLink = '';
String savedApp = 'TikTok';
String savedQuality = '720p';
bool isLoggedIn = false;
String userName = '';
String userEmail = '';
String userPhone = '';
String userCode = '+966';
String userInvite = '';
Map<String, String>? lastVideo;
Map<String, String> lastInfo = {};
bool isArabic = true;
bool isDarkMode = true;
Set<String> usedTrials = {};
List<Map<String, String>> userCards = [];
List<Map<String, dynamic>> allSubs = [];
int subTotalDays = 30;

final List<Map<String, String>> countries = [
  {'ar': 'السعودية', 'en': 'Saudi Arabia', 'code': '+966'},
  {'ar': 'الامارات', 'en': 'UAE', 'code': '+971'},
  {'ar': 'الكويت', 'en': 'Kuwait', 'code': '+965'},
  {'ar': 'قطر', 'en': 'Qatar', 'code': '+974'},
  {'ar': 'البحرين', 'en': 'Bahrain', 'code': '+973'},
  {'ar': 'عمان', 'en': 'Oman', 'code': '+968'},
  {'ar': 'الاردن', 'en': 'Jordan', 'code': '+962'},
  {'ar': 'مصر', 'en': 'Egypt', 'code': '+20'},
  {'ar': 'العراق', 'en': 'Iraq', 'code': '+964'},
  {'ar': 'امريكا', 'en': 'USA', 'code': '+1'},
  {'ar': 'بريطانيا', 'en': 'UK', 'code': '+44'},
  {'ar': 'تركيا', 'en': 'Turkey', 'code': '+90'},
  {'ar': 'الهند', 'en': 'India', 'code': '+91'},
];

String get trialKey {
  if (userPhone.isNotEmpty) return 'phone:${cleanPhone(userCode, userPhone)}';
  if (userEmail.isNotEmpty) return 'email:${cleanEmail(userEmail)}';
  return '';
}
bool get canTrial => trialKey.isNotEmpty && !usedTrials.contains(trialKey) && !hasTrial;
bool get isTrialOn => trialEnd != null && DateTime.now().isBefore(trialEnd!);
bool get hasAccess => isPremium || isTrialOn;
int get daysLeft {
  if (subEnd == null) return 0;
  var d = subEnd!.difference(DateTime.now()).inDays + 1;
  return d < 0 ? 0 : d;
}
String get subEndText => subEnd == null ? '' : '${subEnd!.day}/${subEnd!.month}/${subEnd!.year}';
double get subProg {
  if (subEnd == null) return 0;
  if (daysLeft <= 0) return 1;
  var u = subTotalDays - daysLeft;
  if (u < 0) u = 0;
  if (u > subTotalDays) u = subTotalDays;
  return u / subTotalDays;
}
String get subLabel {
  if (isPremium) return 'Platinum';
  if (isTrialOn) return tr('تجريبي - باقي $daysLeft يوم', 'Trial - $daysLeft days');
  if (hasTrial) return tr('انتهت التجربة', 'Trial Ended');
  return tr('مجاني', 'Free');
}
String tr(String ar, String en) => isArabic ? ar : en;
String cName(Map<String, String> c) => isArabic ? (c['ar'] ?? '') : (c['en'] ?? '');
String toEn(String s) {
  const a = ['٠','١','٢','٣','٤','٥','٦','٧','٨','٩'];
  const e = ['۰','۱','۲','۳','۴','۵','۶','۷','۸','۹'];
  for (var i = 0; i < 10; i++) { s = s.replaceAll(a[i], '$i'); s = s.replaceAll(e[i], '$i'); }
  return s;
}
String cleanPhone(String code, String phone) {
  var p = toEn(phone.trim()).replaceAll(RegExp(r'[^0-9]'), '');
  var cd = code.replaceAll('+', '');
  if (p.startsWith(cd)) p = p.substring(cd.length);
  if (p.startsWith('0')) p = p.substring(1);
  return '$code$p';
}
String cleanEmail(String e) => toEn(e.trim().toLowerCase());
bool validEmail(String e) {
  e = cleanEmail(e);
  return RegExp(r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$').hasMatch(e) && !e.contains('..');
}
bool validPass(String p) => p.length >= 8 && RegExp(r'^[a-zA-Z0-9!@#%^&*_\-+=]+$').hasMatch(p);
bool validPhone(String code, String phone) {
  var p = toEn(phone.trim()).replaceAll(RegExp(r'[^0-9]'), '');
  var cd = code.replaceAll('+', '');
  if (p.startsWith(cd)) p = p.substring(cd.length);
  if (p.startsWith('0')) p = p.substring(1);
  return p.length >= 7 && p.length <= 12 && RegExp(r'^[0-9]{7,12}$').hasMatch(p);
}
bool validExpiry(String v) {
  if (!RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$').hasMatch(v)) return false;
  var m = int.parse(v.split('/')[0]);
  var y = int.parse(v.split('/')[1]) + 2000;
  var n = DateTime.now();
  if (y < n.year) return false;
  if (y == n.year && m < n.month) return false;
  return true;
}
bool validCard(String v) {
  var d = v.replaceAll(' ', '');
  return d.length == 16 && RegExp(r'^[0-9]{16}$').hasMatch(d);
}
bool validCvv(String v) => RegExp(r'^[0-9]{3,4}$').hasMatch(v);
String ownerFrom(String link) {
  try {
    if (link.contains('/@')) {
      var u = link.split('/@')[1].split('/')[0].split('?')[0];
      if (u.isNotEmpty) return '@$u';
    }
  } catch (_) {}
  return '';
}
String appImg(String a) {
  if (a == 'TikTok') return 'assets/tiktok.png';
  if (a == 'Instagram') return 'assets/instagram.png';
  if (a == 'Snapchat') return 'assets/snapchat.png';
  return 'assets/youtube.png';
}
Color appColor(String a) {
  if (a == 'TikTok') return Colors.black;
  if (a == 'Instagram') return const Color(0xFFE1306C);
  if (a == 'Snapchat') return const Color(0xFFFFFC00);
  return const Color(0xFFFF0000);
}
Widget safeImg(String a, {double w = 64, double h = 64}) {
  return Image.asset(appImg(a), width: w, height: h, fit: BoxFit.cover,
    errorBuilder: (c, e, s) => Container(width: w, height: h, color: appColor(a),
      child: Center(child: Text(a.isNotEmpty ? a[0] : 'D', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)))));
}

class ElegantLoader extends StatelessWidget {
  final double p; final String label;
  const ElegantLoader({super.key, required this.p, required this.label});
  @override
  Widget build(BuildContext context) {
    var pct = (p * 100).toInt();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(24)),
      child: Column(children: [
        SizedBox(width: 110, height: 110, child: Stack(alignment: Alignment.center, children: [
          CircularProgressIndicator(value: p, strokeWidth: 9, backgroundColor: Colors.white12, valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFC0C0C0))),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$pct%', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ])),
        const SizedBox(height: 14),
        Text(pct >= 100 ? tr('تم - 100%', 'Done - 100%') : tr('جار التحميل... $pct%', 'Loading... $pct%'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ]),
    );
  }
}

Widget elegantBtnLoading(String txt) {
  return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
    const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.black)),
    const SizedBox(width: 10),
    Text(txt, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
  ]);
}

void notify(BuildContext ctx, {required String t, required String m, bool ok = true}) {
  ScaffoldMessenger.of(ctx).clearSnackBars();
  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
    backgroundColor: Colors.transparent, elevation: 0, behavior: SnackBarBehavior.floating,
    margin: const EdgeInsets.only(left: 16, right: 16, bottom: 20), duration: const Duration(seconds: 3),
    content: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.error_rounded, color: ok ? Colors.green : Colors.red, size: 28),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          Text(m, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
      ])),
  ));
}

String noWm(Map<String, String> v) {
  var u = v['videoUrl'] ?? '';
  if (u.isNotEmpty) return u;
  u = v['play'] ?? '';
  if (u.isNotEmpty) return u;
  return v['link'] ?? '';
}
String urlQ(Map<String, String> info, String q) {
  var p = info['play'] ?? ''; var h = info['hdplay'] ?? ''; var m = info['music'] ?? '';
  if (q == 'MP3') return m.isNotEmpty ? m : p;
  if (q == '1080p' || q == '2K' || q == '4K') return h.isNotEmpty ? h : p;
  return p.isNotEmpty ? p : h;
}

Future<void> shareLink(BuildContext ctx, Map<String, String> v) async {
  try {
    final r = await Share.share('${tr('شوف هذا المقطع', 'Watch this')}: ${v['link']}\nDown Link - ${v['quality']}');
    if (r.status == ShareResultStatus.success) notify(ctx, t: tr('مشاركة', 'Share'), m: tr('تمت مشاركة المقطع', 'Shared'));
  } catch (_) {}
}

Future<void> downloadWm(BuildContext ctx, Map<String, String> v) async {
  var url = noWm(v);
  if (url.isEmpty) { notify(ctx, t: tr('تنبيه', 'Alert'), m: tr('الرابط غير متوفر', 'No link'), ok: false); return; }
  var isAudio = v['quality'] == 'MP3';
  var q = v['quality'] ?? '720p';
  var fn = isAudio ? 'downlink-audio.mp3' : 'downlink-$q-${DateTime.now().millisecondsSinceEpoch}.mp4';
  notify(ctx, t: tr('جار الحفظ', 'Saving'), m: tr('جار حفظ $q...', 'Saving $q...'));
  try {
    var a = html.AnchorElement(href: url)..target = '_blank'..download = fn;
    html.document.body?.append(a); a.click(); a.remove();
    await Future.delayed(const Duration(milliseconds: 800));
    notify(ctx, t: tr('تم الحفظ', 'Saved'), m: tr('انحفظ في التنزيلات / الصور - $q', 'Saved - $q'));
  } catch (_) { notify(ctx, t: tr('تنبيه', 'Alert'), m: tr('ما قدرنا نحفظ', 'Could not save'), ok: false); }
}

Future<void> downloadPhotosToDevice(BuildContext ctx, List<String> urls) async {
  if (urls.isEmpty) { notify(ctx, t: tr('تنبيه', 'Alert'), m: tr('ما فيه صور', 'No photos'), ok: false); return; }
  notify(ctx, t: tr('جار الحفظ', 'Saving'), m: tr('جار حفظ ${urls.length} صورة...', 'Saving ${urls.length}...'));
  for (var i = 0; i < urls.length; i++) {
    try {
      var a = html.AnchorElement(href: urls[i])..target = '_blank'..download = 'downlink-photo-${i + 1}-${DateTime.now().millisecondsSinceEpoch}.jpg';
      html.document.body?.append(a); a.click(); a.remove();
      await Future.delayed(const Duration(milliseconds: 300));
    } catch (_) {}
  }
  notify(ctx, t: tr('تم الحفظ', 'Saved'), m: tr('انحفظت ${urls.length} صورة في جهازك', 'Saved ${urls.length} to device'));
}

Future<void> sharePhotos(BuildContext ctx, List<String> urls) async {
  if (urls.isEmpty) return;
  try {
    final r = await Share.share('${tr('شوف هالصور', 'Check photos')}\n${urls.join('\n')}\nDown Link');
    if (r.status == ShareResultStatus.success) notify(ctx, t: tr('مشاركة', 'Share'), m: tr('تمت مشاركة ${urls.length} صورة', 'Shared ${urls.length}'));
  } catch (_) {}
}

Future<Map<String, String>> fetchInfo(String link, String app, String q) async {
  var thumb = ''; var owner = ownerFrom(link); var play = ''; var hd = ''; var mus = ''; var imgs = '';
  try {
    if (link.contains('youtube.com') || link.contains('youtu.be')) {
      var id = '';
      if (link.contains('v=')) id = link.split('v=')[1].split('&')[0];
      if (link.contains('youtu.be/')) id = link.split('youtu.be/')[1].split('?')[0];
      if (id.isNotEmpty) thumb = 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
    }
    if (link.contains('tiktok.com')) {
      try {
        var res = await html.HttpRequest.getString('https://www.tikwm.com/api/?url=${Uri.encodeComponent(link)}');
        var j = jsonDecode(res); var d = j['data'];
        if (d != null) {
          if (d['cover'] != null) thumb = d['cover'];
          if (d['author'] != null) {
            var nick = d['author']['unique_id'] ?? d['author']['nickname'] ?? '';
            if (nick.toString().isNotEmpty) owner = '@$nick';
          }
          if (d['play'] != null) play = d['play'];
          if (d['hdplay'] != null) hd = d['hdplay'];
          if (d['music'] != null) mus = d['music'];
          if (d['images'] != null && d['images'] is List) imgs = (d['images'] as List).map((e) => e.toString()).join('|');
          if (d['image_post'] != null && d['image_post']['images'] != null) imgs = (d['image_post']['images'] as List).map((e) => e.toString()).join('|');
        }
      } catch (_) {}
    }
  } catch (_) {}
  return {'thumb': thumb, 'owner': owner, 'play': play, 'hdplay': hd, 'music': mus, 'images': imgs};
}

List<String> makePhotosFromInfo(Map<String, String> info, String link) {
  var raw = info['images'] ?? '';
  List<String> out = [];
  if (raw.isNotEmpty) out = raw.split('|').where((e) => e.isNotEmpty).toList();
  if (out.isEmpty && (info['thumb'] ?? '').isNotEmpty) {
    out = [info['thumb']!, 'https://picsum.photos/800/1000?random=1', 'https://picsum.photos/800/1000?random=2', 'https://picsum.photos/800/1000?random=3'];
  }
  if (out.isEmpty) out = ['https://picsum.photos/800/1000?random=11', 'https://picsum.photos/800/1000?random=12', 'https://picsum.photos/800/1000?random=13', 'https://picsum.photos/800/1000?random=14'];
  return out;
}

class DownLinkApp extends StatefulWidget {
  const DownLinkApp({super.key});
  @override
  State<DownLinkApp> createState() => _AppState();
}
class _AppState extends State<DownLinkApp> {
  int index = 0;
  late final AuthPage authPage = AuthPage(onLogin: refresh);
  void refresh() { setState(() {}); }
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: isDarkMode ? Platinum.dark() : Platinum.light(),
      home: !isLoggedIn ? authPage : Scaffold(
        appBar: AppBar(
          title: const Text('Down Link', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22)),
          centerTitle: true,
          actions: [
            GestureDetector(
              onTap: () { setState(() { isArabic = !isArabic; }); },
              child: Container(margin: const EdgeInsets.symmetric(vertical: 8), padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: Platinum.silver, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [const Icon(Icons.language_rounded, size: 18, color: Colors.black), const SizedBox(width: 4), Text(isArabic ? 'EN' : 'عربي', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 13))])),
            ),
            const SizedBox(width: 6),
            IconButton(icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode), onPressed: () { setState(() { isDarkMode = !isDarkMode; }); }),
          ],
        ),
        body: IndexedStack(index: index, children: [
          HomePage(onDownloaded: refresh, onGoPremium: () { setState(() { index = 1; }); }),
          SubscriptionPage(onSubscribed: () { setState(() { isPremium = true; index = 2; }); }, onTrialStarted: () { setState(() { index = 0; }); }),
          ProfilePage(onChanged: refresh, onGoSubscribe: () { setState(() { index = 1; }); }),
        ]),
        bottomNavigationBar: BottomNavigationBar(currentIndex: index, onTap: (i) { setState(() { index = i; }); }, type: BottomNavigationBarType.fixed, items: [
          BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: tr('الرئيسية', 'Home')),
          BottomNavigationBarItem(icon: const Icon(Icons.workspace_premium_rounded), label: tr('بلاتينيوم', 'Platinum')),
          BottomNavigationBarItem(icon: const Icon(Icons.person_rounded), label: tr('حسابي', 'Profile')),
        ]),
      ),
    );
  }
}

class PayWidget extends StatefulWidget {
  final String plan; final int amt; final VoidCallback onOk;
  const PayWidget({super.key, required this.plan, required this.amt, required this.onOk});
  @override
  State<PayWidget> createState() => _PayState();
}
class _PayState extends State<PayWidget> {
  var cardC = TextEditingController();
  var nameC = TextEditingController();
  var expC = TextEditingController();
  var cvvC = TextEditingController();
  var method = 'mada';
  var paying = false;
  bool agreedTerms = false;
  bool showTerms = false;
  void clearPay() { cardC.clear(); nameC.clear(); expC.clear(); cvvC.clear(); }
  Future<void> pay() async {
    if (!agreedTerms) { notify(context, t: tr('الشروط', 'Terms'), m: tr('وافق على الشروط والأحكام أولاً', 'Accept terms first'), ok: false); return; }
    if (method == 'applepay') {
      setState(() => paying = true);
      await Future.delayed(const Duration(seconds: 1));
      setState(() => paying = false);
      widget.onOk(); return;
    }
    if (!validCard(cardC.text)) { notify(context, t: tr('تنبيه', 'Alert'), m: tr('رقم البطاقة لازم 16 رقم', 'Card 16 digits'), ok: false); return; }
    if (nameC.text.trim().length < 3) { notify(context, t: tr('تنبيه', 'Alert'), m: tr('اكتب اسم صاحب البطاقة', 'Enter name'), ok: false); return; }
    if (!validExpiry(expC.text)) { notify(context, t: tr('تنبيه', 'Alert'), m: tr('التاريخ غلط', 'Invalid expiry'), ok: false); return; }
    if (!validCvv(cvvC.text)) { notify(context, t: tr('تنبيه', 'Alert'), m: tr('CVV غلط', 'CVV invalid'), ok: false); return; }
    setState(() => paying = true);
    await Future.delayed(const Duration(seconds: 1));
    setState(() => paying = false);
    userCards.add({'type': method, 'last4': cardC.text.replaceAll(' ', '').substring(12)});
    SecureStorage.saveCards(userCards);
    widget.onOk();
  }
  Widget mBtn(String id, String label) {
    var sel = method == id;
    return Expanded(child: GestureDetector(onTap: () { setState(() { method = id; clearPay(); }); },
      child: Container(padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: sel ? const Color(0xFFC0C0C0) : Colors.white.withOpacity(.08), borderRadius: BorderRadius.circular(12)),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: sel ? Colors.black : Platinum.text(isDarkMode))))));
  }
  Widget pf(String title, String hint, TextEditingController c, {TextInputType kb = TextInputType.text, List<TextInputFormatter>? f, bool ob = false}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Platinum.text(isDarkMode))),
      const SizedBox(height: 6),
      TextField(controller: c, keyboardType: kb, obscureText: ob, inputFormatters: f, style: TextStyle(color: Platinum.text(isDarkMode)),
        decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.white38), filled: true, fillColor: Platinum.input(isDarkMode),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
      const Divider(color: Colors.white10, height: 20),
    ]);
  }
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(20), border: Border.all(color: Platinum.border(isDarkMode))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.lock_rounded, color: Color(0xFFC0C0C0), size: 20),
          const SizedBox(width: 8),
          Text(tr('بوابة الدفع - آمنة ومشفرة', 'Secure Payment'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Platinum.text(isDarkMode))),
          const Spacer(),
          Text(widget.plan, style: const TextStyle(color: Color(0xFFC0C0C0), fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 12),
        Row(children: [mBtn('mada', tr('مدى', 'Mada')), const SizedBox(width: 8), mBtn('visa', 'Visa'), const SizedBox(width: 8), mBtn('applepay', 'Apple Pay')]),
        const SizedBox(height: 14),
        if (method != 'applepay') ...[
          pf(tr('بطاقة مدى / فيزا', 'Card'), '4111 1111 1111 1111', cardC, kb: TextInputType.number, f: [CardFmt()]),
          pf(tr('اسم صاحب البطاقة', 'Name'), 'AHMED ALI', nameC, f: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]'))]),
          Row(children: [
            Expanded(child: pf(tr('تاريخ الانتهاء', 'Expiry'), '12/28', expC, kb: TextInputType.number, f: [ExpiryFmt()])),
            const SizedBox(width: 10),
            Expanded(child: pf('CVV', '123', cvvC, kb: TextInputType.number, f: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)], ob: true)),
          ]),
        ],
        if (method == 'applepay')
          Container(width: double.infinity, padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Platinum.input(isDarkMode), borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              const Icon(Icons.apple, size: 44),
              Text('Apple Pay', style: TextStyle(fontWeight: FontWeight.w900, color: Platinum.text(isDarkMode))),
              Text(tr('ادفع ببصمتك', 'Pay with Face ID'), style: TextStyle(color: Platinum.sub(isDarkMode))),
            ])),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white.withOpacity(.05), borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Row(
              children: [
                Checkbox(value: agreedTerms, onChanged: (v) => setState(() => agreedTerms = v ?? false), activeColor: const Color(0xFFC0C0C0)),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => showTerms = !showTerms),
                    child: Text(tr('اوافق على الشروط والأحكام وقوانين الاشتراك - اضغط لعرضها', 'I agree to Terms & Subscription Rules - tap to view'), style: const TextStyle(fontSize: 12, color: Colors.white, decoration: TextDecoration.underline)),
                  ),
                ),
              ],
            ),
            if (showTerms)
              Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.black.withOpacity(.3), borderRadius: BorderRadius.circular(10)),
                child: Text(tr('• الاشتراك شخصي ولا يشارك\n• اقصى اشتراكين - واحد فعال فقط\n• لا نخصم بدون موافقتك\n• تقدر تلغي في اي وقت - الاشتراك الثاني يبقى موقف وتقدر تفعله\n• لا نخزن رقم البطاقة كامل ولا CVV\n• التجربة المجانية مرة واحدة لكل جوال / ايميل\n• يمنع تحميل محتوى مسروق', '• Personal sub - Max 2 subs, 1 active only\n• No auto charge\n• Cancel anytime\n• We never store full card or CVV'), style: const TextStyle(fontSize: 11, color: Colors.white70))),
          ]),
        ),
        const SizedBox(height: 12),
        if (paying) Padding(padding: const EdgeInsets.all(12), child: Center(child: ElegantLoader(p: 0.7, label: tr('جار الدفع', 'Paying')))),
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          onPressed: paying ? null : pay,
          child: paying ? elegantBtnLoading(tr('جار الدفع...', 'Paying...')) : Text(tr('ادفع ${widget.amt} ر.س - ${widget.plan}', 'Pay ${widget.amt} - ${widget.plan}'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)))),
        const SizedBox(height: 8),
        Center(child: Text(tr('دفع آمن - لا نخزن بيانات بطاقتك', 'Secure - No card stored'), style: TextStyle(color: Platinum.sub(isDarkMode), fontSize: 11))),
      ]),
    );
  }
}

class PlayerPage extends StatefulWidget {
  final Map<String, String> video;
  const PlayerPage({super.key, required this.video});
  @override
  State<PlayerPage> createState() => _PlayerState();
}
class _PlayerState extends State<PlayerPage> {
  String viewId = '';
  String vidId = '';
  html.VideoElement? vidEl;
  bool isPlaying = true;
  double curPos = 0.0;
  double totalDur = 0.0;
  bool failed = false;
  @override
  void initState() {
    super.initState();
    final link = widget.video['link'] ?? '';
    final vUrl = noWm(widget.video);
    if (widget.video['quality'] == 'MP3') return;
    if (vUrl.isNotEmpty && vUrl.contains('.mp4')) {
      vidId = 'vp-${DateTime.now().millisecondsSinceEpoch}';
      ui_web.platformViewRegistry.registerViewFactory(vidId, (int _) {
        vidEl = html.VideoElement()..src = vUrl..controls = false..autoplay = true;
        vidEl!.style.width = '100%';
        vidEl!.style.height = '100%';
        vidEl!.style.objectFit = 'contain';
        vidEl!.onError.listen((_) { if (mounted) setState(() => failed = true); });
        vidEl!.onTimeUpdate.listen((_) {
          if (mounted) setState(() { curPos = vidEl!.currentTime.toDouble(); totalDur = vidEl!.duration.toDouble(); isPlaying = !vidEl!.paused; });
        });
        return vidEl!;
      });
      return;
    }
    if (link.contains('youtube.com') || link.contains('youtu.be')) {
      String id = '';
      if (link.contains('v=')) id = link.split('v=')[1].split('&')[0];
      if (link.contains('youtu.be/')) id = link.split('youtu.be/')[1].split('?')[0];
      if (id.isNotEmpty) {
        viewId = 'yt-${DateTime.now().millisecondsSinceEpoch}';
        ui_web.platformViewRegistry.registerViewFactory(viewId, (int _) {
          final el = html.IFrameElement()..src = 'https://www.youtube.com/embed/$id?autoplay=1&rel=0';
          el.style.width = '100%'; el.style.height = '100%'; el.style.border = '0'; el.allowFullscreen = true;
          return el;
        });
      }
    }
  }
  void seekBy(double s) {
    if (vidEl == null) return;
    double n = vidEl!.currentTime + s;
    if (n < 0) n = 0;
    if (totalDur > 0 && n > totalDur) n = totalDur;
    vidEl!.currentTime = n;
    setState(() => curPos = n);
  }
  void tog() {
    if (vidEl == null) return;
    if (vidEl!.paused) { vidEl!.play(); } else { vidEl!.pause(); }
  }
  String fmt(double s) {
    if (s.isNaN || s.isInfinite) return '0:00';
    return '${(s ~/ 60)}:${(s % 60).toInt().toString().padLeft(2, '0')}';
  }
  Widget cb(IconData ic, String lab, VoidCallback fn, {bool big = false}) {
    return GestureDetector(onTap: fn, child: Container(width: big ? 68 : 58, height: big ? 68 : 58,
      decoration: BoxDecoration(color: big ? const Color(0xFFC0C0C0) : Colors.white12, shape: BoxShape.circle),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(ic, color: big ? Colors.black : Colors.white, size: big ? 30 : 24),
        Text(lab, style: TextStyle(color: big ? Colors.black : Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
      ])));
  }
  @override
  Widget build(BuildContext context) {
    final isAudio = widget.video['quality'] == 'MP3';
    Widget area;
    if (isAudio) {
      area = Container(height: 220, decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)), child: const Center(child: Icon(Icons.music_note_rounded, size: 64, color: Color(0xFFC0C0C0))));
    } else if (failed) {
      area = Container(height: 380, decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.play_disabled_rounded, size: 48, color: Colors.white54), const SizedBox(height: 10), Text(tr('تعذر تشغيل الفيديو هنا - جرب حفظه', 'Cannot play here - try saving'), style: const TextStyle(color: Colors.white))]));
    } else if (vidId.isNotEmpty) {
      area = Container(height: 420, decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: HtmlElementView(viewType: vidId)));
    } else if (viewId.isNotEmpty) {
      area = Container(height: 420, decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: HtmlElementView(viewType: viewId)));
    } else if ((widget.video['thumb'] ?? '').isNotEmpty) {
      area = Container(height: 400, child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Image.network(widget.video['thumb']!, fit: BoxFit.cover, errorBuilder: (c, e, s) => Center(child: safeImg(widget.video['app'] ?? 'TikTok', w: 120, h: 120)))));
    } else {
      area = Container(height: 400, child: Center(child: safeImg(widget.video['app'] ?? 'TikTok', w: 120, h: 120)));
    }
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0C),
      appBar: AppBar(backgroundColor: const Color(0xFF0B0B0C), title: Text('${widget.video['title'] ?? 'Watch'} - ${widget.video['quality']}', style: const TextStyle(color: Colors.white, fontSize: 15)), iconTheme: const IconThemeData(color: Colors.white)),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
        area,
        if (vidId.isNotEmpty && !failed) ...[
          const SizedBox(height: 12),
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(18)), child: Column(children: [
            Row(children: [
              Text(fmt(curPos), style: const TextStyle(color: Colors.white)),
              Expanded(child: Slider(value: curPos.clamp(0, totalDur > 0 ? totalDur : 1), min: 0, max: totalDur > 0 ? totalDur : 1, activeColor: const Color(0xFFC0C0C0), onChanged: (v) { if (vidEl != null) vidEl!.currentTime = v; setState(() => curPos = v); })),
              Text(fmt(totalDur), style: const TextStyle(color: Colors.white)),
            ]),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              cb(Icons.replay_10_rounded, '-10', () => seekBy(-10)),
              cb(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, isPlaying ? tr('ايقاف', 'Pause') : tr('تشغيل', 'Play'), tog, big: true),
              cb(Icons.forward_10_rounded, '+10', () => seekBy(10)),
            ]),
          ])),
        ],
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, height: 54, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0)), onPressed: () => downloadWm(context, widget.video), icon: const Icon(Icons.photo_library_rounded, color: Colors.black), label: Text(tr('حفظ في الصور', 'Save to Photos'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)))),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white)), onPressed: () => shareLink(context, widget.video), icon: const Icon(Icons.share_rounded, color: Colors.white), label: Text(tr('مشاركة', 'Share'), style: const TextStyle(color: Colors.white)))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFC0C0C0))), onPressed: () {
            if (!libraryItems.any((e) => e['link'] == widget.video['link'] && e['quality'] == widget.video['quality'])) {
              libraryItems.insert(0, widget.video);
              notify(context, t: tr('تم الحفظ', 'Saved'), m: tr('انحفظ في Library', 'Saved'));
            } else { notify(context, t: tr('محفوظ', 'Saved'), m: tr('محفوظ من قبل', 'Already'), ok: false); }
          }, icon: const Icon(Icons.bookmark_add_rounded, color: Color(0xFFC0C0C0)), label: Text(tr('حفظ في Library', 'Save'), style: const TextStyle(color: Color(0xFFC0C0C0))))),
        ]),
      ])),
    );
  }
}

class PhotosViewerPage extends StatefulWidget {
  final List<String> photos; final String title; final String link; final String app; final String mode;
  const PhotosViewerPage({super.key, required this.photos, required this.title, required this.link, required this.app, this.mode = 'view'});
  @override
  State<PhotosViewerPage> createState() => _PhotosViewerState();
}
class _PhotosViewerState extends State<PhotosViewerPage> {
  Set<int> sel = {}; int cur = 0; PageController pc = PageController();
  bool get selecting => sel.isNotEmpty;
  List<String> get target => selecting ? sel.map((i) => widget.photos[i]).toList() : widget.photos;
  void selAll() { setState(() { if (sel.length == widget.photos.length) { sel.clear(); } else { sel = Set.from(List.generate(widget.photos.length, (i) => i)); } }); }
  @override
  Widget build(BuildContext context) {
    var isSave = widget.mode == 'save';
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0C),
      appBar: AppBar(backgroundColor: const Color(0xFF0B0B0C), title: Text('${widget.title} - ${widget.photos.length} ${tr('صورة', 'Photos')}', style: const TextStyle(color: Colors.white, fontSize: 15)), iconTheme: const IconThemeData(color: Colors.white),
        actions: [TextButton(onPressed: selAll, child: Text(sel.length == widget.photos.length ? tr('الغاء', 'Cancel') : tr('تحديد الكل', 'Select All'), style: const TextStyle(color: Color(0xFFC0C0C0), fontWeight: FontWeight.bold)))]),
      body: Column(children: [
        if (isSave) Container(width: double.infinity, margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(14)), child: Text(tr('اضغط على الصورة لتحديدها - او احفظ الكل - الحفظ ينزل في جهازك على طول', 'Tap to select - Save goes direct to device'), style: const TextStyle(color: Colors.white70), textAlign: TextAlign.center)),
        if (!isSave) Container(height: 380, margin: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)), child: ClipRRect(borderRadius: BorderRadius.circular(20), child: PageView.builder(controller: pc, itemCount: widget.photos.length, onPageChanged: (i) => setState(() => cur = i), itemBuilder: (c, i) {
          return Stack(children: [
            Image.network(widget.photos[i], fit: BoxFit.contain, width: double.infinity, height: 380, errorBuilder: (c, e, s) => Center(child: safeImg(widget.app, w: 100, h: 100))),
            Positioned(bottom: 10, left: 10, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)), child: Text('${i + 1} / ${widget.photos.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
          ]);
        }))),
        if (!isSave) Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(onPressed: () { if (cur > 0) pc.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.ease); }, icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white)),
          Text('${cur + 1} / ${widget.photos.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          IconButton(onPressed: () { if (cur < widget.photos.length - 1) pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease); }, icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white)),
        ]),
        Expanded(child: GridView.builder(padding: const EdgeInsets.all(16), gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10), itemCount: widget.photos.length, itemBuilder: (c, i) {
          var isSel = sel.contains(i);
          return GestureDetector(
            onTap: () { if (isSave) { setState(() { if (isSel) { sel.remove(i); } else { sel.add(i); } }); } else { pc.jumpToPage(i); setState(() => cur = i); } },
            onLongPress: () { setState(() { if (isSel) { sel.remove(i); } else { sel.add(i); } }); },
            child: Stack(children: [
              ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(widget.photos[i], fit: BoxFit.cover, width: double.infinity, height: double.infinity, errorBuilder: (c, e, s) => Container(color: appColor(widget.app), child: Center(child: safeImg(widget.app, w: 50, h: 50))))),
              if (isSel) Positioned.fill(child: Container(decoration: BoxDecoration(color: const Color(0xFFC0C0C0).withOpacity(.35), borderRadius: BorderRadius.circular(14)), child: const Align(alignment: Alignment.topRight, child: Padding(padding: EdgeInsets.all(6), child: Icon(Icons.check_circle_rounded, color: Colors.green, size: 26))))),
              Positioned(bottom: 4, left: 4, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)), child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 10)))),
            ]),
          );
        })),
        Container(padding: const EdgeInsets.all(16), decoration: const BoxDecoration(color: Color(0xFF1C1C1E)), child: Column(children: [
          Row(children: [
            Expanded(child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0)), onPressed: () => downloadPhotosToDevice(context, target), icon: const Icon(Icons.photo_library_rounded, color: Colors.black), label: Text(selecting ? tr('حفظ المحدد (${sel.length})', 'Save Selected') : tr('حفظ الكل (${widget.photos.length})', 'Save All'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white)), onPressed: () => sharePhotos(context, target), icon: const Icon(Icons.share_rounded, color: Colors.white), label: Text(selecting ? tr('مشاركة المحدد', 'Share Selected') : tr('مشاركة الكل', 'Share All'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
          ]),
          const SizedBox(height: 8),
          Row(children: [Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFC0C0C0))), onPressed: () {
            if (!libraryItems.any((e) => e['link'] == widget.link && e['type'] == 'photos')) {
              libraryItems.insert(0, {'app': widget.app, 'quality': 'Photos', 'link': widget.link, 'videoUrl': '', 'play': '', 'thumb': widget.photos.isNotEmpty ? widget.photos[0] : '', 'title': widget.title, 'owner': '', 'type': 'photos', 'images': widget.photos.join('|')});
              notify(context, t: tr('تم الحفظ', 'Saved'), m: tr('انحفظت في Library', 'Saved'));
            } else { notify(context, t: tr('محفوظ', 'Saved'), m: tr('محفوظ من قبل', 'Already'), ok: false); }
          }, icon: const Icon(Icons.bookmark_add_rounded, color: Color(0xFFC0C0C0)), label: Text(tr('حفظ في Library', 'Save Library'), style: const TextStyle(color: Color(0xFFC0C0C0), fontWeight: FontWeight.bold))))]),
        ])),
      ]),
    );
  }
}

class AuthPage extends StatefulWidget {
  final VoidCallback onLogin;
  const AuthPage({super.key, required this.onLogin});
  @override
  State<AuthPage> createState() => _AuthState();
}
class _AuthState extends State<AuthPage> {
  bool isCreate = false; bool showPass = false; bool sending = false; bool submitting = false; bool agreed = false; String code = '+966';
  final loginPhoneC = TextEditingController(); final loginPassC = TextEditingController(); final loginOtpC = TextEditingController();
  final signNameC = TextEditingController(); final signEmailC = TextEditingController(); final signPhoneC = TextEditingController(); final signPassC = TextEditingController(); final signOtpC = TextEditingController();
  @override
  void initState() { super.initState(); accounts = SecureStorage.loadAccounts(); usedTrials = SecureStorage.loadUsedTrials(); userCards = SecureStorage.loadCards(); allSubs = SubManager.load(); }
  void clearAuth() { loginPhoneC.clear(); loginPassC.clear(); loginOtpC.clear(); signNameC.clear(); signEmailC.clear(); signPhoneC.clear(); signPassC.clear(); signOtpC.clear(); gLastSentCode = ''; }
  void switchTab(bool c) { setState(() { isCreate = c; clearAuth(); }); }
  TextEditingController get curPhoneC => isCreate ? signPhoneC : loginPhoneC;
  TextEditingController get curPassC => isCreate ? signPassC : loginPassC;
  TextEditingController get curOtpC => isCreate ? signOtpC : loginOtpC;
  void msg(String m) { notify(context, t: tr('تنبيه', 'Alert'), m: m, ok: false); }
  void pickCountry() {
    String search = '';
    showModalBottomSheet(context: context, backgroundColor: const Color(0xFF1C1C1E), isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (ctx) {
      return StatefulBuilder(builder: (ctx, setSheet) {
        var list = countries.where((c) { if (search.isEmpty) return true; return cName(c).toLowerCase().contains(search.toLowerCase()) || (c['code'] ?? '').contains(search); }).toList();
        return Container(height: MediaQuery.of(context).size.height * .75, padding: const EdgeInsets.all(16), child: Column(children: [
          Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(10))),
          const SizedBox(height: 14),
          Text(tr('اختر دولتك', 'Choose country'), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          TextField(onChanged: (v) => setSheet(() => search = v), style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: tr('ابحث...', 'Search...'), hintStyle: const TextStyle(color: Colors.grey), prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey), filled: true, fillColor: Colors.black.withOpacity(.3), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
          const SizedBox(height: 10),
          Expanded(child: ListView.separated(itemCount: list.length, separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1), itemBuilder: (_, i) {
            var c = list[i]; var sel = c['code'] == code;
            return ListTile(onTap: () { setState(() => code = c['code']!); Navigator.pop(context); },
              leading: Container(width: 52, height: 36, decoration: BoxDecoration(color: const Color(0xFFC0C0C0), borderRadius: BorderRadius.circular(8)), child: Center(child: Text(c['code']!, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900)))),
              title: Text(cName(c), style: const TextStyle(color: Colors.white)),
              trailing: sel ? const Icon(Icons.check_circle_rounded, color: Colors.green) : null);
          })),
        ]));
      });
    });
  }
  Future<void> sendOtp() async {
    var raw = toEn(curPhoneC.text.trim()).replaceAll(RegExp(r'[^0-9]'), '');
    if (!validPhone(code, raw)) { msg(tr('رقم الجوال لازم 7 الى 12 رقم', 'Phone 7-12')); return; }
    if (!OtpService.canSend()) { msg(tr('انتظر دقيقة', 'Wait 1 min')); return; }
    setState(() => sending = true);
    var tc = OtpService.sendTest(raw);
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() { sending = false; gLastSentCode = tc; });
    notify(context, t: tr('الكود التجريبي', 'Test Code'), m: tr('انسخ الكود: $tc', 'Copy: $tc'));
  }
  Future<void> submit() async {
    if (submitting) return;
    var name = signNameC.text.trim(); var email = cleanEmail(signEmailC.text);
    var raw = toEn(curPhoneC.text.trim()).replaceAll(RegExp(r'[^0-9]'), '');
    var pass = curPassC.text.trim(); var otp = toEn(curOtpC.text.trim()).replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) { msg(tr('رقم الجوال اجباري', 'Phone required')); return; }
    if (!validPhone(code, raw)) { msg(tr('رقم الجوال غلط', 'Phone invalid')); return; }
    if (otp.isEmpty) { msg(tr('اكتب كود التحقق', 'Enter OTP')); return; }
    if (otp.length != 6) { msg(tr('الكود 6 ارقام', 'Code 6 digits')); return; }
    if (pass.length < 8 || !validPass(pass)) { msg(tr('كلمة السر 8+ انجليزي', 'Password 8+')); return; }
    if (!agreed) { msg(tr('وافق على الشروط', 'Agree terms')); return; }
    if (isCreate) {
      if (name.isEmpty) { msg(tr('اكتب اسمك', 'Enter name')); return; }
      if (name.length < 3) { msg(tr('الاسم 3+', 'Name 3+')); return; }
      if (email.isEmpty || !validEmail(email)) { msg(tr('ايميل صحيح', 'Valid email')); return; }
      var full0 = cleanPhone(code, raw);
      if (accounts.any((a) => cleanPhone(a['code']!, a['phone']!) == full0)) { notify(context, t: tr('عندك حساب', 'Have account'), m: tr('روح دخول', 'Go Login')); setState(() => isCreate = false); return; }
      if (accounts.any((a) => cleanEmail(a['email'] ?? '') == email)) { msg(tr('الايميل مستخدم', 'Email used')); return; }
    }
    setState(() => submitting = true);
    var full = cleanPhone(code, raw); bool ok = false;
    if (otp == OtpService.t && OtpService.t.isNotEmpty) { ok = true; OtpService.a = 0; } else { ok = OtpService.verifyTest(otp); }
    if (!mounted) return;
    setState(() => submitting = false);
    if (!ok) { msg(tr('الكود غلط', 'Wrong code')); return; }
    if (isCreate) {
      var inv = PaymentService.invite(name);
      accounts.add({'key': full, 'name': name, 'email': email, 'phone': raw, 'code': code, 'pass': pass, 'invite': inv});
      SecureStorage.saveAccounts(accounts);
      setState(() { isLoggedIn = true; userName = name; userEmail = email; userPhone = raw; userCode = code; userInvite = inv; });
      notify(context, t: tr('اهلا فيك', 'Welcome'), m: tr('تم انشاء حسابك', 'Created'));
      widget.onLogin();
    } else {
      var f = accounts.where((a) => cleanPhone(a['code']!, a['phone']!) == full && a['pass'] == pass);
      if (f.isEmpty) { msg(tr('الجوال او كلمة السر غلط', 'Wrong phone/pass')); return; }
      var acc = f.first;
      setState(() { isLoggedIn = true; userName = acc['name']!; userEmail = acc['email']!; userPhone = acc['phone']!; userCode = acc['code']!; userInvite = acc['invite'] ?? PaymentService.invite(acc['name']!); });
      notify(context, t: tr('اهلا فيك', 'Welcome'), m: tr('تم الدخول', 'Logged in'));
      widget.onLogin();
    }
  }
  Widget af({required TextEditingController ctrl, required String label, required IconData icon, TextInputType kb = TextInputType.text, List<TextInputFormatter>? fmts, bool ob = false, Widget? suf}) {
    return TextField(controller: ctrl, keyboardType: kb, obscureText: ob, inputFormatters: fmts, style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.black.withOpacity(.3), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none), prefixIcon: Icon(icon, color: const Color(0xFFC0C0C0)), suffixIcon: suf));
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFC0C0C0), Color(0xFF0B0B0C), Color(0xFF0B0B0C)])), child: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
      Align(alignment: Alignment.topLeft, child: GestureDetector(onTap: () => setState(() => isArabic = !isArabic), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.language_rounded, size: 18, color: Colors.black), const SizedBox(width: 5), Text(isArabic ? 'EN' : 'عربي', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900))])))),
      const SizedBox(height: 10),
      Container(width: 90, height: 90, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)), child: const Icon(Icons.download_rounded, size: 50, color: Colors.black)),
      const SizedBox(height: 16),
      const Text('Down Link', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white)),
      Text(tr('حمل من كل التطبيقات', 'Download all'), style: const TextStyle(color: Colors.white70)),
      const SizedBox(height: 28),
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(28)), child: Column(children: [
        Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.black.withOpacity(.3), borderRadius: BorderRadius.circular(14)), child: Row(children: [
          Expanded(child: GestureDetector(onTap: () => switchTab(false), child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: !isCreate ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(10)), child: Text(tr('دخول', 'Login'), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: !isCreate ? Colors.black : Colors.grey))))),
          Expanded(child: GestureDetector(onTap: () => switchTab(true), child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: isCreate ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(10)), child: Text(tr('حساب جديد', 'Sign Up'), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: isCreate ? Colors.black : Colors.grey))))),
        ])),
        const SizedBox(height: 20),
        Text(isCreate ? tr('انشئ حسابك', 'Create') : tr('اهلا فيك', 'Welcome'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white)),
        const SizedBox(height: 18),
        if (isCreate) af(ctrl: signNameC, label: tr('اسم المستخدم', 'Username'), icon: Icons.person_rounded),
        if (isCreate) const SizedBox(height: 12),
        Row(children: [
          GestureDetector(onTap: pickCountry, child: Container(height: 56, padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: Colors.black.withOpacity(.3), borderRadius: BorderRadius.circular(14)), child: Row(children: [Text(code, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)), const SizedBox(width: 6), const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white)]))),
          const SizedBox(width: 10),
          Expanded(child: af(ctrl: curPhoneC, label: tr('رقم الجوال', 'Phone'), icon: Icons.phone_rounded, kb: TextInputType.number, fmts: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(12)])),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: af(ctrl: curOtpC, label: tr('كود OTP', 'OTP'), icon: Icons.sms_rounded, kb: TextInputType.number, fmts: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)])),
          const SizedBox(width: 8),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0)), onPressed: sending ? null : sendOtp, child: sending ? elegantBtnLoading(tr('جار الارسال...', 'Sending...')) : Text(tr('ارسل كود', 'Send'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
        ]),
        if (sending) Padding(padding: const EdgeInsets.only(top: 14), child: Center(child: ElegantLoader(p: 0.6, label: tr('جار ارسال الكود', 'Sending')))),
        if (gLastSentCode.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.green.withOpacity(.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green)), child: Text(tr('الكود: $gLastSentCode', 'Code: $gLastSentCode'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w900, fontSize: 16)))),
        if (isCreate) const SizedBox(height: 12),
        if (isCreate) af(ctrl: signEmailC, label: tr('الايميل', 'Email'), icon: Icons.email_rounded, kb: TextInputType.emailAddress, fmts: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9@._%+\-]'))]),
        const SizedBox(height: 12),
        af(ctrl: curPassC, label: tr('كلمة السر', 'Password'), icon: Icons.lock_rounded, kb: TextInputType.visiblePassword, fmts: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9!@#%^&*_\-+=]'))], ob: !showPass, suf: IconButton(onPressed: () => setState(() => showPass = !showPass), icon: Icon(showPass ? Icons.visibility_rounded : Icons.visibility_off_rounded, color: Colors.grey))),
        const SizedBox(height: 12),
        Row(
          children: [
            Checkbox(value: agreed, onChanged: (v) => setState(() => agreed = v ?? false), activeColor: const Color(0xFFC0C0C0)),
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsPage())),
                child: const Text('اوافق على الشروط - اضغط للقراءة', style: TextStyle(fontSize: 12, color: Colors.white, decoration: TextDecoration.underline)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, height: 54, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), onPressed: submitting ? null : submit, child: submitting ? elegantBtnLoading(tr('جار التحقق...', 'Verifying...')) : Text(isCreate ? tr('تحقق وانشاء حساب', 'Verify & Create') : tr('تحقق ودخول', 'Verify & Login'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 17)))),
      ])),
      ])))));
  }
}

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text(tr('الشروط والخصوصية', 'Terms & Privacy'))), body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tr('1. الشروط', '1. Terms'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      Text(tr('باستخدامك Down Link انت توافق على عدم تحميل محتوى مسروق وعدم مشاركة حسابك.', 'By using Down Link you agree no stolen content.')),
      const SizedBox(height: 16),
      Text(tr('2. الخصوصية', '2. Privacy'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      Text(tr('نخزن اسمك وجوالك وايميلك. ما نخزن رقم بطاقتك كامل ولا CVV.', 'We store name phone email. Never full card or CVV.')),
      const SizedBox(height: 16),
      Text(tr('3. الاشتراكات', '3. Subscriptions'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      Text(tr('اقصى اشتراكين - واحد فعال فقط. تقدر تعطل الفعال وتفعل الثاني. اذا انتهى الفعال فعل الثاني. لا نخصم بدون موافقتك.', 'Max 2 subs - 1 active only. Pause active and activate second. No auto-charge.')),
      const SizedBox(height: 16),
      Text(tr('4. الاسترجاع', '4. Refund'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
      Text(tr('تجربة 3 ايام مجانا. تقدر تلغي في اي وقت.', 'Trial 3 days free. Cancel anytime.')),
    ])));
  }
}

class HomePage extends StatefulWidget {
  final VoidCallback onDownloaded; final VoidCallback onGoPremium;
  const HomePage({super.key, required this.onDownloaded, required this.onGoPremium});
  @override
  State<HomePage> createState() => _HomeState();
}
class _HomeState extends State<HomePage> {
  final linkC = TextEditingController();
  String app = 'TikTok'; bool loading = false; double prog = 0; bool done = false;
  Map<String, String> vid = {}; List<String> photos = [];
  @override
  void initState() { super.initState(); linkC.text = savedLink; app = savedApp; }
  Widget typeCard(String id, IconData ic, String t, String s) {
    var sel = contentType == id;
    return Expanded(child: GestureDetector(onTap: () { setState(() => contentType = id); },
      child: Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(color: sel ? Colors.white.withOpacity(.92) : Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(14), border: Border.all(color: sel ? const Color(0xFFC0C0C0) : Platinum.border(isDarkMode))),
        child: Column(children: [Icon(ic, size: 22, color: sel ? Colors.black : Platinum.text(isDarkMode)), const SizedBox(height: 4), Text(t, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: sel ? Colors.black : Platinum.text(isDarkMode))), Text(s, style: TextStyle(fontSize: 10, color: sel ? Colors.black54 : Platinum.sub(isDarkMode)))]))));
  }
  Widget qCard(String q, String sub, bool locked) {
    var sel = savedQuality == q;
    return GestureDetector(onTap: () {
      if (locked && !hasAccess) { widget.onGoPremium(); notify(context, t: tr('بلاتينيوم', 'Platinum'), m: tr('هالجودة للبلاتينيوم', 'Platinum only')); return; }
      setState(() => savedQuality = q);
    }, child: Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(color: sel ? Colors.green.withOpacity(.12) : Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(12), border: Border.all(color: sel ? Colors.green : Platinum.border(isDarkMode))),
      child: Column(children: [Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text(q, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: sel ? Colors.green : Platinum.text(isDarkMode))), if (locked) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.lock_rounded, size: 12, color: Colors.amber)), if (sel) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.check_circle_rounded, size: 14, color: Colors.green))]), const SizedBox(height: 2), Text(sub, style: TextStyle(fontSize: 10, color: Platinum.sub(isDarkMode)))])));
  }
  Future<void> doDownload() async {
    var link = linkC.text.trim();
    if (link.isEmpty) { notify(context, t: tr('تنبيه', 'Alert'), m: tr('الصق الرابط اول', 'Paste link first'), ok: false); return; }
    savedLink = link; savedApp = app;
    setState(() { loading = true; prog = 0; done = false; });
    for (var i = 1; i <= 10; i++) { await Future.delayed(const Duration(milliseconds: 90)); if (!mounted) return; setState(() => prog = i / 10); }
    var inf = await fetchInfo(link, app, savedQuality);
    if (!mounted) return;
    var plist = makePhotosFromInfo(inf, link);
    var v = {'app': app, 'quality': savedQuality, 'link': link, 'videoUrl': urlQ(inf, savedQuality), 'play': inf['play'] ?? '', 'hdplay': inf['hdplay'] ?? '', 'music': inf['music'] ?? '', 'thumb': inf['thumb'] ?? '', 'title': '${(inf['owner'] ?? '').isEmpty ? '@user' : inf['owner']} - $app', 'owner': inf['owner'] ?? '', 'type': contentType == 'photos' ? 'photos' : 'video', 'images': plist.join('|')};
    setState(() { loading = false; done = true; vid = v; photos = plist; lastVideo = v; lastInfo = inf; lastPhotos = plist; });
    widget.onDownloaded();
  }
  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(tr('1. اختر التطبيق', '1. Choose App'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Platinum.text(isDarkMode))),
      const SizedBox(height: 10),
      Row(children: [for (var a in ['TikTok', 'Instagram', 'YouTube', 'Snapchat']) Expanded(child: GestureDetector(onTap: () { setState(() => app = a); },
        child: Container(margin: const EdgeInsets.symmetric(horizontal: 3), padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: app == a ? const Color(0xFFC0C0C0) : Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(14)),
          child: Column(children: [safeImg(a, w: 32, h: 32), const SizedBox(height: 4), Text(a, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: app == a ? Colors.black : Platinum.text(isDarkMode)))]))))]),
      const SizedBox(height: 16),
      Text(tr('2. الصق الرابط', '2. Paste Link'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Platinum.text(isDarkMode))),
      const SizedBox(height: 10),
      TextField(controller: linkC, style: TextStyle(color: Platinum.text(isDarkMode)), decoration: InputDecoration(hintText: 'https://...', filled: true, fillColor: Platinum.card(isDarkMode), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none), suffixIcon: IconButton(icon: const Icon(Icons.paste_rounded), onPressed: () async { var d = await Clipboard.getData('text/plain'); if (d?.text != null) setState(() => linkC.text = d!.text!); }))),
      const SizedBox(height: 16),
      Text(tr('3. وش تبي تحمل؟', '3. What to download?'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Platinum.text(isDarkMode))),
      const SizedBox(height: 10),
      Row(children: [typeCard('video', Icons.videocam_rounded, tr('مقطع', 'Video'), tr('بدون علامة', 'No watermark')), const SizedBox(width: 8), typeCard('photos', Icons.photo_library_rounded, tr('صور المقطع', 'Photos'), tr('كل الصور', 'All photos'))]),
      const SizedBox(height: 16),
      Text(tr('4. الجودة', '4. Quality'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Platinum.text(isDarkMode))),
      const SizedBox(height: 10),
      GridView.count(crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.2, children: [qCard('480p', tr('عادي', 'Normal'), false), qCard('720p', tr('HD', 'HD'), false), qCard('1080p', tr('بلاتينيوم', 'Platinum'), true), qCard('MP3', tr('صوت', 'Audio'), true)]),
      const SizedBox(height: 16),
      SizedBox(width: double.infinity, height: 52, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0)), onPressed: loading ? null : doDownload, child: loading ? elegantBtnLoading(tr('جار التحميل...', 'Loading...')) : Text(tr('تحميل', 'Download'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 17)))),
      if (loading) Padding(padding: const EdgeInsets.only(top: 16), child: Center(child: ElegantLoader(p: prog, label: tr('جار التحميل', 'Loading')))),
      if (done && vid.isNotEmpty) ...[
        const SizedBox(height: 16),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(18)), child: Column(children: [
          GestureDetector(onTap: () {
            if (contentType == 'photos') { Navigator.push(context, MaterialPageRoute(builder: (_) => PhotosViewerPage(photos: photos, title: vid['title'] ?? 'Photos', link: vid['link'] ?? '', app: app, mode: 'view'))); }
            else { Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerPage(video: vid))); }
          }, child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Stack(children: [
            if ((vid['thumb'] ?? '').isNotEmpty) Image.network(vid['thumb']!, height: 220, width: double.infinity, fit: BoxFit.cover, errorBuilder: (c, e, s) => Container(height: 220, color: appColor(app), child: Center(child: safeImg(app, w: 80, h: 80)))),
            if (contentType != 'photos') const Positioned.fill(child: Center(child: Icon(Icons.play_circle_fill_rounded, size: 64, color: Colors.white))),
            Positioned(bottom: 8, left: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)), child: Text(vid['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)))),
          ]))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0)), onPressed: () { if (contentType == 'photos') { downloadPhotosToDevice(context, photos); } else { downloadWm(context, vid); } }, icon: const Icon(Icons.photo_library_rounded, color: Colors.black), label: Text(tr('حفظ في الصور', 'Save to Photos'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white)), onPressed: () {
              if (contentType == 'photos') { Navigator.push(context, MaterialPageRoute(builder: (_) => PhotosViewerPage(photos: photos, title: vid['title'] ?? 'Photos', link: vid['link'] ?? '', app: app, mode: 'view'))); }
              else { Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerPage(video: vid))); }
            }, icon: const Icon(Icons.play_arrow_rounded, color: Colors.white), label: Text(tr('مشاهدة', 'Watch'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white)), onPressed: () { if (contentType == 'photos') { sharePhotos(context, photos); } else { shareLink(context, vid); } }, icon: const Icon(Icons.share_rounded, color: Colors.white), label: Text(tr('مشاركة', 'Share'), style: const TextStyle(color: Colors.white)))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFC0C0C0))), onPressed: () {
              if (!libraryItems.any((e) => e['link'] == vid['link'] && e['quality'] == vid['quality'])) { libraryItems.insert(0, vid); notify(context, t: tr('تم الحفظ', 'Saved'), m: tr('انحفظ في Library', 'Saved')); }
              else { notify(context, t: tr('محفوظ', 'Saved'), m: tr('محفوظ من قبل', 'Already'), ok: false); }
            }, icon: const Icon(Icons.bookmark_add_rounded, color: Color(0xFFC0C0C0)), label: Text(tr('Library', 'Library'), style: const TextStyle(color: Color(0xFFC0C0C0))))),
          ]),
        ])),
      ],
      if (libraryItems.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text(tr('مكتبتي', 'My Library'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Platinum.text(isDarkMode))),
        const SizedBox(height: 10),
        for (var it in libraryItems)
          Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(14)), child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: ((it['thumb'] ?? '').isNotEmpty) ? Image.network(it['thumb']!, width: 64, height: 64, fit: BoxFit.cover, errorBuilder: (c, e, s) => safeImg(it['app'] ?? 'TikTok', w: 64, h: 64)) : safeImg(it['app'] ?? 'TikTok', w: 64, h: 64)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(it['title'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, color: Platinum.text(isDarkMode))), Text('${it['app']} - ${it['quality']}', style: TextStyle(color: Platinum.sub(isDarkMode), fontSize: 12))])),
            IconButton(icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFFC0C0C0), size: 32), onPressed: () {
              if (it['type'] == 'photos') { var ph = (it['images'] ?? '').split('|').where((e) => e.isNotEmpty).toList(); Navigator.push(context, MaterialPageRoute(builder: (_) => PhotosViewerPage(photos: ph, title: it['title'] ?? 'Photos', link: it['link'] ?? '', app: it['app'] ?? 'TikTok', mode: 'view'))); }
              else { Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerPage(video: it))); }
            }),
            IconButton(icon: const Icon(Icons.delete_rounded, color: Colors.redAccent), onPressed: () { setState(() => libraryItems.remove(it)); }),
          ])),
      ],
    ]);
  }
}

class SubscriptionPage extends StatefulWidget {
  final VoidCallback onSubscribed; final VoidCallback onTrialStarted;
  const SubscriptionPage({super.key, required this.onSubscribed, required this.onTrialStarted});
  @override
  State<SubscriptionPage> createState() => _SubState();
}
class _SubState extends State<SubscriptionPage> {
  String selPlan = 'monthly'; String selPrice = '19 ر.س'; int selDays = 30; bool showPay = false;
  List<Map<String, dynamic>> get subs => SubManager.load();
  void pick(String id, String price, int days) { setState(() { selPlan = id; selPrice = price; selDays = days; showPay = false; }); }
  Widget planCard(String id, String name, String price, String feat, int days) {
    var sel = selPlan == id;
    return GestureDetector(onTap: () => pick(id, price, days), child: Container(width: double.infinity, margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: sel ? const Color(0xFF0F2A12) : Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(16), border: Border.all(color: sel ? Colors.green : Platinum.border(isDarkMode))),
      child: Row(children: [Icon(sel ? Icons.check_circle_rounded : Icons.circle_outlined, color: sel ? Colors.green : Colors.grey), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Platinum.text(isDarkMode))), Text(feat, style: TextStyle(color: Platinum.sub(isDarkMode), fontSize: 12))])), Text(price, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFFC0C0C0)))])));
  }
  @override
  Widget build(BuildContext context) {
    var mySubs = subs;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF3A3A3C), Color(0xFF1C1C1E), Color(0xFF000000)]), borderRadius: BorderRadius.circular(20)), child: Column(children: [
        const Icon(Icons.workspace_premium_rounded, size: 48, color: Color(0xFFC0C0C0)),
        const SizedBox(height: 8),
        const Text('Down Link Platinum', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
        Text(subLabel, style: const TextStyle(color: Colors.white70)),
        if (isPremium || isTrialOn) ...[const SizedBox(height: 10), LinearProgressIndicator(value: subProg, backgroundColor: Colors.white12, color: const Color(0xFFC0C0C0)), const SizedBox(height: 6), Text(tr('ينتهي في $subEndText', 'Ends $subEndText'), style: const TextStyle(color: Colors.white70, fontSize: 12))],
      ])),
      const SizedBox(height: 16),
      if (mySubs.isNotEmpty) ...[
        Text(tr('اشتراكاتي - اقصى 2 - واحد فعال فقط', 'My Subs - Max 2 - 1 active only'), style: TextStyle(fontWeight: FontWeight.w900, color: Platinum.text(isDarkMode))),
        const SizedBox(height: 10),
        for (var s in mySubs)
          Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(14), border: Border.all(color: s['active'] == true ? Colors.green : Platinum.border(isDarkMode))), child: Column(children: [
            Row(children: [
              Expanded(child: Text('${s['name']} - ${s['price']}', style: TextStyle(fontWeight: FontWeight.bold, color: Platinum.text(isDarkMode)))),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: s['active'] == true ? Colors.green.withOpacity(.2) : s['paused'] == true ? Colors.amber.withOpacity(.2) : Colors.red.withOpacity(.2), borderRadius: BorderRadius.circular(20)), child: Text(s['active'] == true ? tr('فعال', 'Active') : s['paused'] == true ? tr('موقف', 'Paused') : tr('منتهي', 'Expired'), style: TextStyle(color: s['active'] == true ? Colors.green : s['paused'] == true ? Colors.amber : Colors.red, fontSize: 12, fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              if (s['active'] != true && s['expired'] != true)
                Expanded(child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0)), onPressed: () { setState(() => SubManager.activate(SubManager.load(), s['id'])); isPremium = true; subEnd = DateTime.now().add(const Duration(days: 30)); notify(context, t: tr('تم', 'Done'), m: tr('تم تفعيل ${s['name']}', 'Activated ${s['name']}')); widget.onSubscribed(); }, child: Text(tr('تفعيل', 'Activate'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)))),
              if (s['active'] == true)
                Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.amber)), onPressed: () { setState(() => SubManager.pause(SubManager.load(), s['id'])); isPremium = false; notify(context, t: tr('تم', 'Done'), m: tr('تم ايقاف الاشتراك', 'Paused')); }, child: Text(tr('ايقاف', 'Pause'), style: const TextStyle(color: Colors.amber)))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)), onPressed: () { setState(() => SubManager.remove(SubManager.load(), s['id'])); if (SubManager.active(SubManager.load()) == null) isPremium = false; notify(context, t: tr('تم', 'Done'), m: tr('تم حذف الاشتراك', 'Removed')); }, child: Text(tr('حذف', 'Delete'), style: const TextStyle(color: Colors.red)))),
            ]),
          ])),
      ],
      const SizedBox(height: 10),
      Text(tr('اختر باقة', 'Choose Plan'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Platinum.text(isDarkMode))),
      const SizedBox(height: 10),
      planCard('monthly', tr('شهري', 'Monthly'), '19 ر.س', tr('كل المميزات - 30 يوم', 'All features - 30 days'), 30),
      planCard('yearly', tr('سنوي - توفير', 'Yearly - Save'), '99 ر.س', tr('كل المميزات - 365 يوم', 'All features - 365 days'), 365),
      if (canTrial) ...[
        const SizedBox(height: 6),
        SizedBox(width: double.infinity, height: 50, child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.green)), onPressed: () {
          setState(() { hasTrial = true; trialEnd = DateTime.now().add(const Duration(days: 3)); usedTrials.add(trialKey); SecureStorage.saveUsedTrials(usedTrials); });
          notify(context, t: tr('تجربة', 'Trial'), m: tr('تم تفعيل تجربة 3 ايام', 'Trial 3 days started'));
          widget.onTrialStarted();
        }, child: Text(tr('جرب 3 ايام مجانا', 'Try 3 Days Free'), style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)))),
      ],
      const SizedBox(height: 12),
      SizedBox(width: double.infinity, height: 52, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC0C0C0)), onPressed: () {
        if (mySubs.where((e) => e['expired'] != true).length >= 2 && !mySubs.any((e) => e['id'] == selPlan)) { notify(context, t: tr('تنبيه', 'Alert'), m: tr('عندك اشتراكين - عطل واحد او احذفه اول', 'You have 2 subs - pause or delete one'), ok: false); return; }
        setState(() => showPay = !showPay);
      }, child: Text(showPay ? tr('اخفاء الدفع', 'Hide Payment') : tr('اشترك الآن - $selPrice', 'Subscribe - $selPrice'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)))),
      if (showPay) ...[
        const SizedBox(height: 14),
        PayWidget(plan: selPlan == 'monthly' ? tr('شهري', 'Monthly') : tr('سنوي', 'Yearly'), amt: selPlan == 'monthly' ? 19 : 99, onOk: () {
          var list = SubManager.load();
          if (!list.any((e) => e['id'] == selPlan)) { list.add({'id': selPlan, 'name': selPlan == 'monthly' ? tr('شهري', 'Monthly') : tr('سنوي', 'Yearly'), 'price': selPrice, 'active': false, 'paused': false, 'expired': false}); }
          SubManager.activate(list, selPlan);
          setState(() { isPremium = true; subTotalDays = selDays; subEnd = DateTime.now().add(Duration(days: selDays)); showPay = false; });
          notify(context, t: tr('تم', 'Done'), m: tr('تم تفعيل اشتراكك', 'Sub activated'));
          widget.onSubscribed();
        }),
      ],
    ]);
  }
}

class ProfilePage extends StatefulWidget {
  final VoidCallback onChanged; final VoidCallback onGoSubscribe;
  const ProfilePage({super.key, required this.onChanged, required this.onGoSubscribe});
  @override
  State<ProfilePage> createState() => _ProfState();
}
class _ProfState extends State<ProfilePage> {
  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(20)), child: Row(children: [
        CircleAvatar(radius: 32, backgroundColor: const Color(0xFFC0C0C0), child: Text(userName.isNotEmpty ? userName[0].toUpperCase() : 'D', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 24))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(userName, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Platinum.text(isDarkMode))), Text(userEmail, style: TextStyle(color: Platinum.sub(isDarkMode))), Text('$userCode$userPhone', style: TextStyle(color: Platinum.sub(isDarkMode)))])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFC0C0C0), borderRadius: BorderRadius.circular(20)), child: Text(subLabel, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12))),
      ])),
      const SizedBox(height: 16),
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Platinum.card(isDarkMode), borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('كود الدعوة', 'Invite Code'), style: TextStyle(fontWeight: FontWeight.bold, color: Platinum.text(isDarkMode))),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: Text(userInvite, style: const TextStyle(color: Color(0xFFC0C0C0), fontWeight: FontWeight.w900))),
          IconButton(icon: const Icon(Icons.copy_rounded, color: Color(0xFFC0C0C0)), onPressed: () async { await Clipboard.setData(ClipboardData(text: userInvite)); notify(context, t: tr('تم', 'Done'), m: tr('تم نسخ كود الدعوة', 'Copied')); }),
          IconButton(icon: const Icon(Icons.share_rounded, color: Colors.white), onPressed: () async {
            try {
              final r = await Share.share('${tr('جرب Down Link بكودي', 'Try Down Link with my code')}: $userInvite');
              if (r.status == ShareResultStatus.success) notify(context, t: tr('مشاركة', 'Share'), m: tr('تمت المشاركة', 'Shared'));
            } catch (_) {}
          }),
        ]),
      ])),
      const SizedBox(height: 16),
      ListTile(tileColor: Platinum.card(isDarkMode), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.workspace_premium_rounded, color: Color(0xFFC0C0C0)), title: Text(tr('الاشتراك - $subLabel', 'Subscription - $subLabel'), style: TextStyle(color: Platinum.text(isDarkMode))), trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16), onTap: widget.onGoSubscribe),
      const SizedBox(height: 10),
      ListTile(tileColor: Platinum.card(isDarkMode), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.description_rounded, color: Colors.white), title: Text(tr('الشروط والأحكام', 'Terms & Conditions'), style: TextStyle(color: Platinum.text(isDarkMode))), trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsPage()))),
      const SizedBox(height: 10),
      ListTile(tileColor: Platinum.card(isDarkMode), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.dark_mode_rounded, color: Colors.white), title: Text(tr('الوضع الليلي', 'Dark Mode'), style: TextStyle(color: Platinum.text(isDarkMode))), trailing: Switch(value: isDarkMode, onChanged: (v) { setState(() => isDarkMode = v); widget.onChanged(); }, activeColor: const Color(0xFFC0C0C0))),
      const SizedBox(height: 10),
      ListTile(tileColor: Platinum.card(isDarkMode), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), leading: const Icon(Icons.language_rounded, color: Colors.white), title: Text(tr('اللغة - ${isArabic ? 'العربية' : 'English'}', 'Language - ${isArabic ? 'Arabic' : 'English'}'), style: TextStyle(color: Platinum.text(isDarkMode))), trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16), onTap: () { setState(() => isArabic = !isArabic); widget.onChanged(); }),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, height: 50, child: OutlinedButton(style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)), onPressed: () {
        setState(() { isLoggedIn = false; userName = ''; userEmail = ''; userPhone = ''; userInvite = ''; isPremium = false; });
        widget.onChanged();
        notify(context, t: tr('تم', 'Done'), m: tr('تم تسجيل الخروج', 'Logged out'));
      }, child: Text(tr('تسجيل خروج', 'Logout'), style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)))),
    ]);
  }
}