import 'package:flutter/widgets.dart';

class Copy {
  const Copy(this.ar);
  final bool ar;
  static Copy of(BuildContext context) =>
      Copy(Localizations.localeOf(context).languageCode == 'ar');
  String t(String arabic, String english) => ar ? arabic : english;
  String get home => t('اكتشف', 'Discover');
  String get shop => t('المتجر', 'Shop');
  String get saved => t('المفضلة', 'Saved');
  String get bag => t('حقيبتي', 'My bag');
  String get account => t('حسابي', 'Account');
  String get all => t('الكل', 'All');
  String category(String id) => switch (id) {
    'seating' => t('الجلوس', 'Seating'),
    'lighting' => t('الإضاءة', 'Lighting'),
    'tables' => t('الطاولات', 'Tables'),
    'decor' => t('الديكور', 'Decor'),
    'storage' => t('التخزين', 'Storage'),
    _ => all,
  };
  String money(int minor) {
    final amount = minor / 100;
    final value = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    return ar ? '$value ج.م' : 'EGP $value';
  }

  String status(String value) => switch (value) {
    'placed' => t('تم استلام الطلب', 'Order received'),
    'confirmed' => t('قيد التجهيز', 'Preparing'),
    'shipped' => t('في الطريق إليك', 'On its way'),
    'delivered' => t('تم التوصيل', 'Delivered'),
    'cancelled' => t('ملغي', 'Cancelled'),
    _ => value,
  };
  String get genericError => t(
    'تعذر إتمام العملية. تحقق من الاتصال وحاول مجددًا.',
    'We could not complete that. Check your connection and try again.',
  );
}
