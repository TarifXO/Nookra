import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../core/brand.dart';
import '../../core/copy.dart';
import '../../core/store_controller.dart';
import '../../domain/models.dart';
import '../widgets/common.dart';
import '../widgets/furniture_art.dart';
import 'auth_screen.dart';

class BagScreen extends StatelessWidget {
  const BagScreen({super.key, required this.store});
  final StoreController store;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    if (store.cart.isEmpty) {
      return EmptyState(
        icon: Icons.shopping_bag_outlined,
        title: copy.t('حقيبتك تنتظر اختياراتك', 'Good things belong here'),
        message: copy.t(
          'قطعتك القادمة المفضلة تبعد لمسة واحدة.',
          'Your next favorite piece is just a tap away.',
        ),
        action: copy.t('اكتشف القطع', 'Discover the collection'),
        onAction: () => store.navigate(1),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy.t('قطعك الجميلة.', 'Your good finds.'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 5),
          Text(
            copy.t(
              'خطوة أقرب لبيت يشبهك.',
              'One step closer to a space that feels like you.',
            ),
            style: const TextStyle(color: Brand.muted),
          ),
          const SizedBox(height: 24),
          ...store.cart.map((line) => _line(context, line)),
          const SizedBox(height: 20),
          _Coupon(store: store),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                PriceRow(
                  copy.t('قيمة القطع', 'Subtotal'),
                  copy.money(store.quote.subtotalMinor),
                ),
                if (store.quote.discountMinor > 0)
                  PriceRow(
                    copy.t('خصم الترحيب', 'Welcome discount'),
                    '− ${copy.money(store.quote.discountMinor)}',
                  ),
                PriceRow(
                  copy.t('التوصيل', 'Delivery'),
                  store.quote.shippingMinor == 0
                      ? copy.t('على حسابنا', 'On us')
                      : copy.money(store.quote.shippingMinor),
                ),
                const Divider(height: 27),
                PriceRow(
                  copy.t('الإجمالي', 'Total'),
                  copy.money(store.quote.totalMinor),
                  bold: true,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _checkout(context),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text(
                      copy.t('متابعة لإتمام الطلب', 'Continue to checkout'),
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                Text(
                  copy.t(
                    'الدفع عند الاستلام · دون رسوم خفية',
                    'Cash on delivery · No hidden fees',
                  ),
                  style: const TextStyle(fontSize: 11, color: Brand.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, CartLine line) {
    final copy = Copy.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Row(
        children: [
          Container(
            width: 92,
            height: 104,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: line.product.color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: FurnitureArt(
              kind: line.product.kind,
              color: line.product.color,
              imageUrl: line.product.imageUrl,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.category(line.product.category),
                  style: const TextStyle(fontSize: 10, color: Brand.muted),
                ),
                Text(
                  line.product.name(copy.ar),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  copy.money(line.totalMinor),
                  style: const TextStyle(fontSize: 13),
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: copy.t('تقليل الكمية', 'Decrease quantity'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          store.changeQuantity(line.product.id, -1),
                      icon: Icon(
                        line.quantity == 1
                            ? Icons.delete_outline
                            : Icons.remove_rounded,
                        size: 18,
                      ),
                    ),
                    Text(
                      line.quantity.toString(),
                      style: const TextStyle(fontSize: 13),
                    ),
                    IconButton(
                      tooltip: copy.t('زيادة الكمية', 'Increase quantity'),
                      visualDensity: VisualDensity.compact,
                      onPressed: line.quantity >= line.product.stock
                          ? null
                          : () => store.changeQuantity(line.product.id, 1),
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkout(BuildContext context) async {
    if (store.identity == null) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => AuthScreen(store: store)));
    }
    if (!context.mounted || store.identity == null) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CheckoutScreen(store: store)),
    );
  }
}

class _Coupon extends StatefulWidget {
  const _Coupon({required this.store});
  final StoreController store;
  @override
  State<_Coupon> createState() => _CouponState();
}

class _CouponState extends State<_Coupon> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: copy.t('رمز الخصم', 'Promo code'),
              prefixIcon: const Icon(Icons.local_offer_outlined, size: 19),
            ),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: () {
            final code = controller.text.trim().toUpperCase();
            if (code.isNotEmpty && code != 'WELCOME10') {
              toast(
                context,
                copy.t('رمز الخصم غير صالح', 'This code is not valid'),
              );
              return;
            }
            widget.store.setCoupon(code);
            toast(
              context,
              code.isEmpty
                  ? copy.t('أُزيل الخصم', 'Promo removed')
                  : copy.t(
                      'أُضيف خصم الترحيب ١٠٪',
                      'Your 10% welcome discount is applied',
                    ),
            );
          },
          child: Text(copy.t('تطبيق', 'Apply')),
        ),
      ],
    );
  }
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.store});
  final StoreController store;
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      phone = TextEditingController(),
      city = TextEditingController(),
      street = TextEditingController();
  String? error;
  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    city.dispose();
    street.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, child) {
      final copy = Copy.of(context), store = widget.store;
      return Scaffold(
        appBar: AppBar(
          title: Text(copy.t('اللمسة الأخيرة', 'The finishing touch')),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.t(
                        'إلى أين نرسل قطعك؟',
                        'Where should your pieces go?',
                      ),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      copy.t(
                        'أضف عنوانك وسنتولى الباقي.',
                        'Add your details. We will take it from here.',
                      ),
                      style: const TextStyle(color: Brand.muted),
                    ),
                    const SizedBox(height: 25),
                    _field(name, copy.t('الاسم الكامل', 'Full name'), max: 100),
                    _field(
                      phone,
                      copy.t('رقم الهاتف', 'Phone number'),
                      phoneField: true,
                      max: 24,
                    ),
                    _field(city, copy.t('المدينة', 'City'), max: 100),
                    _field(
                      street,
                      copy.t('العنوان بالتفصيل', 'Street, building, apartment'),
                      lines: 3,
                      max: 300,
                    ),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Brand.clay.withValues(alpha: .3),
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.payments_outlined,
                            color: Brand.clay,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  copy.t(
                                    'الدفع عند الاستلام',
                                    'Cash on delivery',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  copy.t(
                                    'ادفع بعد وصول طلبك.',
                                    'Pay when your order arrives.',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Brand.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 17),
                    PriceRow(
                      copy.t('إجمالي الطلب', 'Order total'),
                      copy.money(store.quote.totalMinor),
                      bold: true,
                    ),
                    Text(
                      copy.t(
                        'يتم تأكيد السعر والمخزون عند إرسال الطلب.',
                        'Price and availability are confirmed when your order is submitted.',
                      ),
                      style: const TextStyle(fontSize: 11, color: Brand.muted),
                    ),
                    if (store.demo)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          copy.t(
                            'وضع تجريبي: لن يُرسل طلب حقيقي.',
                            'Demo mode: this does not submit a real order.',
                          ),
                          style: const TextStyle(
                            color: Brand.clay,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: store.busy ? null : _place,
                        child: store.busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(copy.t('تأكيد الطلب', 'Place my order')),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  Widget _field(
    TextEditingController controller,
    String label, {
    int lines = 1,
    int max = 100,
    bool phoneField = false,
  }) {
    final copy = Copy.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        maxLines: lines,
        maxLength: max,
        keyboardType: phoneField ? TextInputType.phone : TextInputType.text,
        autofillHints: phoneField
            ? const [AutofillHints.telephoneNumber]
            : null,
        decoration: InputDecoration(labelText: label, counterText: ''),
        validator: (value) {
          if (value == null || value.trim().length < 2) {
            return copy.t('يرجى إكمال هذا الحقل', 'Please complete this field');
          }
          if (phoneField && value.replaceAll(RegExp(r'\D'), '').length < 7) {
            return copy.t('أدخل رقم هاتف صحيحًا', 'Enter a valid phone number');
          }
          return null;
        },
      ),
    );
  }

  Future<void> _place() async {
    if (!form.currentState!.validate()) {
      return;
    }
    setState(() => error = null);
    try {
      final order = await widget.store.checkout(
        DeliveryAddress(
          name: name.text,
          phone: phone.text,
          city: city.text,
          street: street.text,
        ),
      );
      if (!mounted) {
        return;
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderSuccess(order: order, store: widget.store),
        ),
      );
    } catch (failure) {
      if (mounted) {
        final copy = Copy.of(context);
        final code = failure is FirebaseException ? failure.code : '';
        setState(
          () => error = code == 'bag-limit'
              ? copy.t(
                  'يمكن أن يحتوي الطلب على ٨ قطع مختلفة بحد أقصى. قسّم الحقيبة إلى طلبين.',
                  'An order can contain up to 8 distinct pieces. Split this bag into two orders.',
                )
              : code == 'order-limit'
              ? copy.t(
                  'وصلت لحد الطلبات في الساعة. حاول لاحقًا.',
                  'Hourly order limit reached. Please try later.',
                )
              : code == 'unavailable-product'
              ? copy.t(
                  'إحدى القطع لم تعد متاحة بالكمية المطلوبة. راجع حقيبتك.',
                  'A piece is no longer available in that quantity. Review your bag.',
                )
              : Copy.of(context).t(
                  'تعذر تأكيد الطلب. راجع توفر القطع والاتصال ثم حاول مجددًا. إعادة المحاولة آمنة.',
                  'We could not confirm your order. Check availability and connection, then retry. Retrying is safe.',
                ),
        );
      }
    }
  }
}

class OrderSuccess extends StatelessWidget {
  const OrderSuccess({super.key, required this.order, required this.store});
  final StoreOrder order;
  final StoreController store;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false),
      body: Reveal(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Brand.ink.withValues(alpha: .10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Brand.ink,
                    size: 56,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  copy.t(
                    'أشياء جميلة في الطريق.',
                    'Good things are on their way.',
                  ),
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  copy.t(
                    'استلمنا طلبك. تابع مراحله من حسابك.',
                    'Your order is in. Follow its journey from your account.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Brand.muted),
                ),
                const SizedBox(height: 19),
                SelectableText(
                  order.id,
                  style: const TextStyle(fontSize: 12, color: Brand.clay),
                ),
                const SizedBox(height: 8),
                Text(
                  copy.money(order.totalMinor),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 27),
                FilledButton(
                  onPressed: () {
                    store.navigate(4);
                    Navigator.pop(context);
                  },
                  child: Text(copy.t('متابعة الطلب', 'Track my order')),
                ),
                TextButton(
                  onPressed: () {
                    store.navigate(1);
                    Navigator.pop(context);
                  },
                  child: Text(
                    copy.t('العودة للمتجر', 'Back to the collection'),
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
