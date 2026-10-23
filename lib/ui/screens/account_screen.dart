import 'package:flutter/material.dart';
import '../../core/brand.dart';
import '../../data/commerce_repository.dart';
import '../../core/copy.dart';
import '../../core/store_controller.dart';
import '../../domain/models.dart';
import '../widgets/common.dart';
import 'auth_screen.dart';
import 'merchant_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.store});
  final StoreController store;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy.t('أهلًا، في مساحتك.', 'Your own little corner.'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Brand.ink,
              borderRadius: BorderRadius.circular(23),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 25,
                  backgroundColor: Color(0xFF405B4D),
                  child: Icon(Icons.person_outline, color: Colors.white),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.identity == null
                            ? copy.t('زائرنا العزيز', 'Make yourself at home')
                            : store.identity!.displayName.isNotEmpty
                            ? store.identity!.displayName
                            : copy.t('سعيدون بوجودك', 'Good to have you here'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (store.identity != null)
                        Text(
                          store.identity!.email,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFBDCCBF),
                          ),
                        ),
                    ],
                  ),
                ),
                if (store.identity == null)
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => AuthScreen(store: store),
                      ),
                    ),
                    child: Text(copy.t('دخول', 'Sign in')),
                  ),
              ],
            ),
          ),
          if (store.identity != null)
            _setting(
              Icons.badge_outlined,
              copy.t('تعديل الاسم', 'Edit name'),
              onTap: () => _editName(context),
            ),
          SectionTitle(copy.t('على ذوقك', 'Make it yours')),
          _setting(
            Icons.language_rounded,
            copy.t('اللغة', 'Language'),
            trailing: Text(store.arabic ? 'العربية' : 'English'),
            onTap: () => _language(context),
          ),
          _setting(
            Icons.dark_mode_outlined,
            copy.t('المظهر الداكن', 'Dark appearance'),
            trailing: Switch(
              value: store.dark,
              onChanged: (_) => store.toggleDark(),
            ),
          ),
          _setting(
            Icons.info_outline,
            copy.t('عن نوكرا والسياسات', 'About Nookra & policies'),
            onTap: () => _about(context),
          ),
          if (store.demo)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Brand.clay.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  copy.t(
                    'معاينة تجريبية · البيانات والطلبات على هذا الجهاز فقط.',
                    'Demo preview · Data and orders stay on this device.',
                  ),
                  style: const TextStyle(color: Brand.clay, fontSize: 12),
                ),
              ),
            ),
          if (!store.isMerchant)
            _setting(
              Icons.admin_panel_settings_outlined,
              copy.t('دخول الإدارة', 'Admin sign-in'),
              onTap: () => _admin(context),
            ),
          if (store.isMerchant)
            _setting(
              Icons.dashboard_customize_outlined,
              copy.t('مساحة التاجر', 'Merchant workspace'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => MerchantScreen(store: store),
                ),
              ),
            ),
          SectionTitle(
            copy.t('رحلة طلباتك', 'Your pieces, on their way'),
            subtitle: copy.t(
              'من اختيارك، حتى باب بيتك',
              'From your wishlist to your doorstep',
            ),
          ),
          if (store.ordersError)
            Text(
              copy.t(
                'تعذر تحميل الطلبات. حاول مجددًا.',
                'Could not load orders. Please try again.',
              ),
            )
          else if (store.orders.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  const Icon(Icons.inventory_2_outlined, color: Brand.muted),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      copy.t(
                        'ستظهر طلباتك هنا بعد أول اختيار جميل.',
                        'Your orders will appear here after your first good find.',
                      ),
                      style: const TextStyle(color: Brand.muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            )
          else
            ...store.orders.map((order) => OrderTile(order: order)),
          if (store.identity != null) ...[
            const SizedBox(height: 25),
            _setting(
              Icons.logout_rounded,
              copy.t('تسجيل الخروج', 'Sign out'),
              onTap: () => store.signOut(),
            ),
            _setting(
              Icons.person_remove_outlined,
              copy.t('حذف الحساب', 'Delete account'),
              onTap: () => _delete(context),
            ),
          ],
          const SizedBox(height: 27),
          Center(
            child: Text(
              copy.t('نوكرا · تفاصيل لحياة أجمل', 'NOOKRA · CONSIDERED LIVING'),
              style: const TextStyle(
                color: Brand.muted,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _NameDialog(store: store),
  );

  Future<void> _language(BuildContext context) async {
    final selected = await showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(Copy.of(context).t('لغة التطبيق', 'App language')),
        children: [
          ListTile(
            title: const Text('العربية'),
            trailing: store.arabic ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, true),
          ),
          ListTile(
            title: const Text('English'),
            trailing: !store.arabic ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
    if (selected != null && selected != store.arabic) {
      await store.toggleLanguage();
    }
  }

  Future<void> _admin(BuildContext context) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => AuthScreen(store: store, admin: true)),
    );
    if (context.mounted && store.isMerchant) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => MerchantScreen(store: store)),
      );
    }
  }

  Widget _setting(
    IconData icon,
    String label, {
    Widget? trailing,
    VoidCallback? onTap,
  }) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, size: 22),
    title: Text(label, style: const TextStyle(fontSize: 13)),
    trailing: trailing ?? const Icon(Icons.chevron_right_rounded, size: 19),
    onTap: onTap,
  );
  void _about(BuildContext context) {
    final copy = Copy.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                copy.t('مساحة تعكسك.', 'A space that reflects you.'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 15),
              Text(
                copy.t(
                  'نوكرا متجر للمنزل والمعيشة، بقطع مختارة وتصميم يقدّر البساطة.',
                  'Nookra is a considered home and living store, built around simple, lasting design.',
                ),
              ),
              const SizedBox(height: 18),
              Text(
                copy.t('الخصوصية', 'Privacy'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                copy.t(
                  'نستخدم البريد الإلكتروني لتسجيل الدخول وبيانات العنوان والهاتف لتوصيل الطلبات. لا نخزن بيانات البطاقات. يمكنك طلب حذف حسابك من هذه الشاشة. تفاصيل الطلبات قد تُحتفظ بها للوفاء بالتزامات المتجر.',
                  'We use your email for sign-in and your address and phone to fulfill orders. We do not store card details. You can request account deletion from this screen. Order records may be retained to meet store obligations.',
                ),
              ),
              const SizedBox(height: 18),
              Text(
                copy.t('التوصيل والإرجاع', 'Delivery & returns'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                copy.t(
                  'التوصيل ٦٥ ج.م ومجاني للطلبات من ١٥٠٠ ج.م بعد الخصم. الدفع عند الاستلام. مدة التوصيل وشروط الإرجاع يحددها المتجر قبل إطلاق الخدمة؛ تواصل معنا للتفاصيل.',
                  'Delivery is EGP 65, free from EGP 1,500 after discount. Cash on delivery. Delivery times and return terms must be confirmed by the store before launch; contact us for details.',
                ),
              ),
              const SizedBox(height: 16),
              SelectableText(
                Brand.supportEmail,
                style: const TextStyle(color: Brand.clay),
              ),
              if (store.demo)
                Text(
                  copy.t(
                    'هذه نسخة تجريبية غير مخصصة لطلبات حقيقية.',
                    'This is a demonstration, not a live ordering service.',
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final copy = Copy.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy.t('حذف حسابك؟', 'Delete your account?')),
        content: Text(
          copy.t(
            'سيتم حذف حساب الدخول وملفك الشخصي. قد يحتفظ المتجر بسجلات الطلبات للالتزامات التشغيلية. هذا الإجراء لا يمكن التراجع عنه.',
            'Your sign-in account and profile will be removed. The store may retain order records for operational obligations. This action cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(copy.t('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.t('حذف الحساب', 'Delete account')),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await store.deleteAccount();
      if (context.mounted) {
        toast(context, copy.t('تم حذف الحساب', 'Account deleted'));
      }
    } catch (_) {
      if (context.mounted) {
        toast(
          context,
          copy.t(
            'تعذر الحذف. سجّل الدخول مجددًا ثم حاول مرة أخرى.',
            'Could not delete the account. Sign in again and retry.',
          ),
        );
      }
    }
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.store});
  final StoreController store;
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final controller = TextEditingController(
    text: widget.store.identity?.displayName ?? '',
  );
  final form = GlobalKey<FormState>();
  bool saving = false;
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    return PopScope<Object?>(
      canPop: !saving,
      child: AlertDialog(
        title: Text(copy.t('اسمك في نوكرا', 'Your name in Nookra')),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: controller,
                autofocus: true,
                maxLength: 80,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: copy.t('الاسم', 'Your name'),
                ),
                validator: (value) {
                  try {
                    normalizeDisplayName(value ?? '');
                    return null;
                  } on ArgumentError {
                    return copy.t(
                      'أدخل اسمًا من حرفين إلى ٨٠ حرفًا',
                      'Enter a name between 2 and 80 characters',
                    );
                  }
                },
              ),
              if (error != null)
                Text(error!, style: const TextStyle(color: Brand.clay)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: Text(copy.t('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: saving ? null : _save,
            child: Text(copy.t('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.store.updateDisplayName(controller.text);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = Copy.of(context).genericError;
        });
      }
    }
  }
}

class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order, this.onStatus});
  final StoreOrder order;
  final ValueChanged<String>? onStatus;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    const steps = ['placed', 'confirmed', 'shipped', 'delivered'];
    final index = steps.indexOf(order.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        border: Border.all(color: Brand.line.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          order.id,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${copy.status(order.status)} · ${copy.money(order.totalMinor)}',
          style: const TextStyle(fontSize: 11, color: Brand.clay),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        children: [
          if (index >= 0)
            Row(
              children: List.generate(
                4,
                (i) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    height: 5,
                    decoration: BoxDecoration(
                      color: i <= index ? Brand.clay : Brand.line,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 13),
          ...order.items.map(
            (item) => PriceRow(
              '${item[copy.ar ? 'nameAr' : 'nameEn'] ?? ''} × ${item['quantity']}',
              copy.money(
                ((item['priceMinor'] as num?)?.toInt() ?? 0) *
                    ((item['quantity'] as num?)?.toInt() ?? 0),
              ),
            ),
          ),
          PriceRow(
            copy.t('التوصيل', 'Delivery'),
            copy.money(order.shippingMinor),
          ),
          if (order.discountMinor > 0)
            PriceRow(
              copy.t('الخصم', 'Discount'),
              '− ${copy.money(order.discountMinor)}',
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '${order.address.city} · ${order.address.street}',
              style: const TextStyle(fontSize: 11, color: Brand.muted),
            ),
          ),
          if (onStatus != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: DropdownButtonFormField<String>(
                initialValue: order.status,
                decoration: InputDecoration(
                  labelText: copy.t('حالة الطلب', 'Order status'),
                ),
                items: [...steps, 'cancelled']
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(copy.status(status)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    onStatus!(value);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}
