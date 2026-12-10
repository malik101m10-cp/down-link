import 'dart:convert';
import 'dart:html' as html;

enum PayMethod { mada, visa, applepay }

class PaymentResult {
  final bool success;
  final String message;
  final String? subId;
  PaymentResult({required this.success, required this.message, this.subId});
}

// نظام الاشتراكات: اقصى 2 - واحد فعال فقط
class SubManager {
  static const String _key = 'dl_sub_manager_v2';
  static List<Map<String, dynamic>> load() {
    try {
      final raw = html.window.localStorage[_key];
      if (raw == null || raw.isEmpty) return [];
      final List l = jsonDecode(raw);
      return l.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  static void save(List<Map<String, dynamic>> s) {
    html.window.localStorage[_key] = jsonEncode(s);
  }

  static Map<String, dynamic>? active(List<Map<String, dynamic>> s) {
    for (var e in s) {
      if (e['active'] == true && e['expired'] != true) return e;
    }
    return null;
  }

  static bool canAdd(List<Map<String, dynamic>> s, String id) {
    if (s.any((e) => e['id'] == id && e['expired'] != true)) return false;
    var alive = s.where((e) => e['expired'] != true).length;
    return alive < 2;
  }

  static List<Map<String, dynamic>> activate(
      List<Map<String, dynamic>> s, String id) {
    for (var e in s) {
      if (e['id'] == id) {
        e['active'] = true;
        e['paused'] = false;
        e['expired'] = false;
        e['startedAt'] = DateTime.now().toIso8601String();
      } else if (e['active'] == true) {
        e['active'] = false;
        e['paused'] = true;
      }
    }
    save(s);
    return s;
  }

  static List<Map<String, dynamic>> pause(
      List<Map<String, dynamic>> s, String id) {
    for (var e in s) {
      if (e['id'] == id) {
        e['active'] = false;
        e['paused'] = true;
      }
    }
    save(s);
    return s;
  }

  static List<Map<String, dynamic>> expire(
      List<Map<String, dynamic>> s, String id) {
    for (var e in s) {
      if (e['id'] == id) {
        e['active'] = false;
        e['expired'] = true;
        e['paused'] = false;
      }
    }
    save(s);
    return s;
  }

  static List<Map<String, dynamic>> remove(
      List<Map<String, dynamic>> s, String id) {
    s.removeWhere((e) => e['id'] == id);
    save(s);
    return s;
  }
}

class SubPaymentService {
  static const String _key = 'dl_payment_subs';
  static bool isValidCard(String number) {
    final n = number.replaceAll(' ', '').replaceAll('-', '');
    if (n.length < 16) return false;
    int sum = 0;
    bool alt = false;
    for (int i = n.length - 1; i >= 0; i--) {
      int d = int.tryParse(n[i]) ?? -1;
      if (d < 0) return false;
      if (alt) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
      alt = !alt;
    }
    return sum % 10 == 0;
  }

  static bool isValidExpiry(String exp) {
    final p = exp.split('/');
    if (p.length != 2) return false;
    final m = int.tryParse(p[0]) ?? 0;
    final y = int.tryParse(p[1]) ?? 0;
    if (m < 1 || m > 12) return false;
    if (y < 26) return false;
    return true;
  }

  static bool isValidCvv(String cvv) {
    return cvv.length >= 3 && cvv.length <= 4 && int.tryParse(cvv) != null;
  }

  static List<Map<String, dynamic>> loadSubs() {
    return SubManager.load();
  }

  static void saveSubs(List<Map<String, dynamic>> subs) {
    SubManager.save(subs);
  }

  static Future<PaymentResult> pay(
      {required PayMethod method,
      required String subId,
      required String price,
      required bool acceptedTerms,
      String cardNumber = '',
      String holder = '',
      String expiry = '',
      String cvv = ''}) async {
    if (!acceptedTerms)
      return PaymentResult(
          success: false, message: 'وافق على الشروط والأحكام أولاً');
    if (method != PayMethod.applepay) {
      if (!isValidCard(cardNumber))
        return PaymentResult(success: false, message: 'رقم البطاقة غير صحيح');
      if (holder.trim().isEmpty)
        return PaymentResult(success: false, message: 'اكتب اسم صاحب البطاقة');
      if (!isValidExpiry(expiry))
        return PaymentResult(
            success: false, message: 'تاريخ الانتهاء غير صحيح');
      if (!isValidCvv(cvv))
        return PaymentResult(success: false, message: 'CVV غير صحيح');
    }
    await Future.delayed(const Duration(seconds: 1));
    var subs = SubManager.load();
    if (subs.isEmpty) {
      subs = [
        {
          'id': 'monthly',
          'name': 'شهري',
          'price': '19 ر.س',
          'active': false,
          'paused': false,
          'expired': false
        },
        {
          'id': 'yearly',
          'name': 'سنوي',
          'price': '99 ر.س',
          'active': false,
          'paused': false,
          'expired': false
        }
      ];
    }
    // منع الاشتراك الثالث - اقصى 2
    if (!subs.any((e) => e['id'] == subId) && !SubManager.canAdd(subs, subId)) {
      return PaymentResult(
          success: false,
          message: 'عندك اشتراكين - عطل واحد او الغه قبل ما تشترك بجديد');
    }
    if (!subs.any((e) => e['id'] == subId)) {
      subs.add({
        'id': subId,
        'name': subId,
        'price': price,
        'active': false,
        'paused': false,
        'expired': false
      });
    }
    SubManager.activate(subs, subId);
    return PaymentResult(
        success: true, message: 'تم الدفع وتفعيل الاشتراك', subId: subId);
  }
}
