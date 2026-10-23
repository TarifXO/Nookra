import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/brand.dart';
import '../../data/commerce_repository.dart';
import '../../core/copy.dart';
import '../../core/store_controller.dart';
import '../../domain/models.dart';
import '../widgets/common.dart';
import 'account_screen.dart';

class MerchantScreen extends StatefulWidget {
  const MerchantScreen({super.key, required this.store});
  final StoreController store;
  @override
  State<MerchantScreen> createState() => _MerchantScreenState();
}

class _MerchantScreenState extends State<MerchantScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, child) {
      final copy = Copy.of(context), store = widget.store;
      if (!store.isMerchant) {
        return Scaffold(
          appBar: AppBar(),
          body: EmptyState(
            icon: Icons.lock_outline,
            title: copy.t('للتاجر فقط', 'Merchant access only'),
            message: copy.t(
              'يتطلب هذا القسم صلاحية إدارة المتجر.',
              'This workspace requires store administrator access.',
            ),
          ),
        );
      }
      final revenue = store.merchantOrders
          .where((o) => o.status == 'delivered')
          .fold<int>(0, (sum, o) => sum + o.totalMinor);
      return Scaffold(
        appBar: AppBar(
          title: Text(copy.t('مساحة التاجر', 'Merchant workspace')),
        ),
        floatingActionButton: tab == 0
            ? FloatingActionButton.extended(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.add),
                label: Text(copy.t('قطعة جديدة', 'New piece')),
              )
            : null,
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.t('كل شيء، في مكانه.', 'Everything in its place.'),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _stat(
                        copy.t('الطلبات', 'Orders'),
                        store.merchantOrders.length.toString(),
                      ),
                      _stat(
                        copy.t('إيراد الطلبات المُسلّمة', 'Delivered revenue'),
                        copy.money(revenue),
                      ),
                      _stat(
                        copy.t('مخزون منخفض', 'Low stock'),
                        store.products
                            .where((p) => p.stock <= 3)
                            .length
                            .toString(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 0,
                        label: Text(copy.t('المنتجات', 'Products')),
                        icon: const Icon(Icons.chair_outlined),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text(copy.t('الطلبات', 'Orders')),
                        icon: const Icon(Icons.inventory_2_outlined),
                      ),
                    ],
                    selected: {tab},
                    onSelectionChanged: (value) =>
                        setState(() => tab = value.first),
                  ),
                  const SizedBox(height: 20),
                  if (tab == 0)
                    ...store.products.map(
                      (product) => ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: product.color.withValues(alpha: .15),
                          child: Icon(
                            Icons.chair_outlined,
                            color: product.color,
                          ),
                        ),
                        title: Text(
                          product.name(copy.ar),
                          style: const TextStyle(fontSize: 14),
                        ),
                        subtitle: Text(
                          '${copy.money(product.priceMinor)} · ${copy.t('المخزون: ', 'Stock: ')}${product.stock}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: IconButton(
                          tooltip: copy.t('تعديل', 'Edit'),
                          onPressed: () => _edit(context, product),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ),
                    )
                  else if (store.merchantOrders.isEmpty)
                    EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: copy.t(
                        'بانتظار أول طلب',
                        'Ready for the first order',
                      ),
                      message: copy.t(
                        'ستظهر طلبات العملاء هنا فور وصولها.',
                        'Customer orders will appear here as they arrive.',
                      ),
                    )
                  else
                    ...store.merchantOrders.map(
                      (order) => OrderTile(
                        order: order,
                        onStatus: (status) async {
                          try {
                            await store.repository.updateOrderStatus(
                              order.id,
                              status,
                            );
                          } catch (_) {
                            if (context.mounted) {
                              toast(
                                context,
                                copy.t(
                                  'تعذر تغيير الحالة. تأكد من ترتيب مراحل الطلب.',
                                  'Could not change status. Check the order stage sequence.',
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
  Widget _stat(String label, String value) => Container(
    width: 200,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Brand.clay.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        Text(label, style: const TextStyle(color: Brand.muted, fontSize: 11)),
      ],
    ),
  );
  Future<void> _edit(BuildContext context, [Product? product]) =>
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ProductEditor(store: widget.store, product: product),
        ),
      );
}

class ProductEditor extends StatefulWidget {
  const ProductEditor({super.key, required this.store, this.product});
  final StoreController store;
  final Product? product;
  @override
  State<ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<ProductEditor> {
  final form = GlobalKey<FormState>();
  late final ar = TextEditingController(text: widget.product?.nameAr),
      en = TextEditingController(text: widget.product?.nameEn),
      price = TextEditingController(
        text: widget.product == null
            ? ''
            : (widget.product!.priceMinor / 100).toStringAsFixed(2),
      ),
      stock = TextEditingController(
        text: (widget.product?.stock ?? 10).toString(),
      ),
      descriptionAr = TextEditingController(
        text: widget.product?.descriptionAr,
      ),
      descriptionEn = TextEditingController(
        text: widget.product?.descriptionEn,
      ),
      image = TextEditingController(text: widget.product?.imageUrl);
  late String category = widget.product?.category ?? 'seating';
  late FurnitureKind kind = widget.product?.kind ?? FurnitureKind.chair;
  late int color = widget.product?.colorValue ?? 0xFFB97550;
  late bool featured = widget.product?.featured ?? false;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final controller in [
      ar,
      en,
      price,
      stock,
      descriptionAr,
      descriptionEn,
      image,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.t('تفاصيل القطعة', 'Piece details'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: form,
              child: Column(
                children: [
                  _field(ar, copy.t('الاسم بالعربية', 'Arabic name')),
                  _field(en, copy.t('الاسم بالإنجليزية', 'English name')),
                  _field(
                    price,
                    copy.t('السعر بالجنيه المصري', 'Price in EGP'),
                    number: true,
                  ),
                  _field(
                    stock,
                    copy.t('الكمية المتاحة', 'Stock quantity'),
                    number: true,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(
                      labelText: copy.t('التصنيف', 'Category'),
                    ),
                    items: ['seating', 'lighting', 'tables', 'decor', 'storage']
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(copy.category(value)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => category = value!),
                  ),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<FurnitureKind>(
                    initialValue: kind,
                    decoration: InputDecoration(
                      labelText: copy.t(
                        'شكل الرسم التوضيحي',
                        'Illustration style',
                      ),
                    ),
                    items: FurnitureKind.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(_kind(copy, value)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => kind = value!),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    children:
                        [
                              0xFFB97550,
                              0xFF6B7965,
                              0xFFD2AB72,
                              0xFF9D7351,
                              0xFFCDBDA2,
                            ]
                            .map(
                              (value) => IconButton(
                                tooltip: copy.t('لون القطعة', 'Piece color'),
                                style: IconButton.styleFrom(
                                  backgroundColor: Color(value),
                                ),
                                onPressed: () => setState(() => color = value),
                                icon: Icon(
                                  color == value ? Icons.check : Icons.circle,
                                  color: color == value
                                      ? Colors.white
                                      : Colors.transparent,
                                ),
                              ),
                            )
                            .toList(),
                  ),
                  _field(
                    descriptionAr,
                    copy.t('الوصف بالعربية', 'Arabic description'),
                    lines: 3,
                  ),
                  _field(
                    descriptionEn,
                    copy.t('الوصف بالإنجليزية', 'English description'),
                    lines: 3,
                  ),
                  _field(
                    image,
                    copy.t(
                      'رابط صورة HTTPS (اختياري)',
                      'HTTPS image URL (optional)',
                    ),
                    required: false,
                  ),
                  if (!widget.store.demo && Brand.storageUploadsEnabled)
                    OutlinedButton.icon(
                      onPressed: busy ? null : _upload,
                      icon: const Icon(Icons.upload_outlined),
                      label: Text(
                        copy.t('رفع صورة من الجهاز', 'Upload an image'),
                      ),
                    ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: featured,
                    onChanged: (value) => setState(() => featured = value),
                    title: Text(
                      copy.t('عرض في الصفحة الرئيسية', 'Feature on Discover'),
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        error!,
                        style: const TextStyle(color: Brand.clay),
                      ),
                    ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy ? null : _save,
                      child: Text(
                        busy
                            ? copy.t('جارٍ الحفظ…', 'Saving…')
                            : copy.t('حفظ القطعة', 'Save piece'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 35),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _kind(Copy copy, FurnitureKind kind) => switch (kind) {
    FurnitureKind.chair => copy.t('كرسي', 'Chair'),
    FurnitureKind.sofa => copy.t('أريكة', 'Sofa'),
    FurnitureKind.lamp => copy.t('مصباح', 'Lamp'),
    FurnitureKind.table => copy.t('طاولة', 'Table'),
    FurnitureKind.vase => copy.t('مزهرية', 'Vase'),
    FurnitureKind.shelf => copy.t('رفوف', 'Shelf'),
  };
  Widget _field(
    TextEditingController controller,
    String label, {
    bool number = false,
    bool required = true,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: TextFormField(
      controller: controller,
      maxLines: lines,
      maxLength: lines > 1 ? 2000 : 300,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      decoration: InputDecoration(labelText: label, counterText: ''),
      validator: (value) {
        if (required && (value?.trim().isEmpty ?? true)) {
          return Copy.of(
            context,
          ).t('هذا الحقل مطلوب', 'This field is required');
        }
        if (number) {
          final parsed = num.tryParse(value ?? '');
          if (parsed == null ||
              !parsed.isFinite ||
              parsed < 0 ||
              (controller == stock && parsed != parsed.roundToDouble())) {
            return Copy.of(context).t('أدخل قيمة صحيحة', 'Enter a valid value');
          }
        }
        if (controller == image &&
            (value?.isNotEmpty ?? false) &&
            !(Uri.tryParse(value!)?.isScheme('https') ?? false)) {
          return Copy.of(
            context,
          ).t('استخدم رابط HTTPS صحيحًا', 'Use a valid HTTPS URL');
        }
        return null;
      },
    ),
  );
  Future<void> _upload() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1800,
      imageQuality: 85,
    );
    if (picked == null) {
      return;
    }
    setState(() => busy = true);
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw StateError('Image too large');
      }
      final url = await widget.store.repository.uploadProductImage(
        picked.name,
        bytes,
      );
      if (mounted) {
        image.text = url;
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = Copy.of(context).t(
            'تعذر رفع الصورة. استخدم صورة أصغر من ٥ ميجابايت.',
            'Could not upload the image. Use an image under 5 MB.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> _save() async {
    if (!form.currentState!.validate()) {
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.store.repository.saveProduct(
        Product(
          id:
              widget.product?.id ??
              'piece-${DateTime.now().microsecondsSinceEpoch}',
          nameAr: ar.text.trim(),
          nameEn: en.text.trim(),
          category: category,
          priceMinor: (double.parse(price.text) * 100).round(),
          stock: int.parse(stock.text),
          kind: kind,
          colorValue: color,
          descriptionAr: descriptionAr.text.trim(),
          descriptionEn: descriptionEn.text.trim(),
          imageUrl: image.text.trim(),
          featured: featured,
          active: widget.product?.active ?? true,
          compareAtMinor:
              (widget.product?.compareAtMinor ?? 0) >
                  (double.parse(price.text) * 100).round()
              ? widget.product!.compareAtMinor
              : null,
        ),
        expectedStock: widget.product?.stock,
      );
      if (mounted) {
        Navigator.pop(context);
      }
    } on ProductStockConflict {
      if (mounted) {
        setState(
          () => error = Copy.of(context).t(
            'تغير المخزون أثناء التعديل. أغلق المحرر وافتح القطعة مجددًا لتحديث الكمية.',
            'Stock changed while editing. Close and reopen this piece to load the current quantity.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = Copy.of(context).genericError);
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }
}
