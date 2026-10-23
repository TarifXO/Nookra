import 'package:flutter/material.dart';
import '../../core/brand.dart';
import '../../core/copy.dart';
import '../../core/store_controller.dart';
import '../../domain/models.dart';
import '../widgets/common.dart';
import '../widgets/furniture_art.dart';

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key, required this.product, required this.store});
  final Product product;
  final StoreController store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, child) {
      final copy = Copy.of(context);
      final current =
          store.products.where((p) => p.id == product.id).firstOrNull ??
          product;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            copy.t('التفاصيل تصنع الفرق', 'It is all in the details'),
            style: const TextStyle(fontSize: 14),
          ),
          actions: [
            IconButton(
              tooltip: copy.saved,
              onPressed: () => store.toggleFavorite(product.id),
              icon: Icon(
                store.favorites.contains(product.id)
                    ? Icons.favorite
                    : Icons.favorite_border,
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 15),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.t('السعر', 'Price'),
                        style: const TextStyle(
                          color: Brand.muted,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        copy.money(current.priceMinor),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: current.stock < 1
                      ? null
                      : () async {
                          final added = await store.add(current);
                          if (context.mounted) {
                            toast(
                              context,
                              added
                                  ? copy.t(
                                      'أُضيف إلى حقيبتك',
                                      'Added to your bag',
                                    )
                                  : copy.t(
                                      'وصلت للكمية المتاحة',
                                      'Available quantity reached',
                                    ),
                            );
                          }
                        },
                  icon: const Icon(Icons.shopping_bag_outlined, size: 19),
                  label: Text(
                    current.stock < 1
                        ? copy.t('نفدت الكمية', 'Sold out')
                        : copy.t('أضف للحقيبة', 'Add to bag'),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Hero(
                      tag: 'product-${product.id}',
                      child: Container(
                        height: MediaQuery.sizeOf(context).width > 650
                            ? 420
                            : 340,
                        width: double.infinity,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: product.color.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: FurnitureArt(
                          kind: product.kind,
                          color: product.color,
                          imageUrl: product.imageUrl,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(25),
                    child: Reveal(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy.category(product.category),
                            style: const TextStyle(
                              color: Brand.clay,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            product.name(copy.ar),
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: product.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: product.color.withValues(
                                        alpha: .3,
                                      ),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 9),
                              Text(
                                copy.t('اللون المعروض', 'Color as shown'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Brand.muted,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.circle,
                                size: 7,
                                color: current.stock > 0
                                    ? Brand.ink
                                    : Brand.clay,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                current.stock > 0
                                    ? copy.t('متوفر', 'In stock')
                                    : copy.t('غير متوفر', 'Out of stock'),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                          const SizedBox(height: 23),
                          Text(
                            copy.t(
                              'صُممت لتعيش معك',
                              'Designed to live with you',
                            ),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 9),
                          Text(
                            product.description(copy.ar),
                            style: const TextStyle(
                              color: Brand.muted,
                              height: 1.9,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Divider(),
                          _detail(
                            Icons.local_shipping_outlined,
                            copy.t(
                              'توصيل مجاني للطلبات من ١٥٠٠ ج.م',
                              'Free delivery on orders from EGP 1,500',
                            ),
                          ),
                          _detail(
                            Icons.payments_outlined,
                            copy.t('الدفع عند الاستلام', 'Cash on delivery'),
                          ),
                          ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(
                              copy.t('العناية بقطعتك', 'Caring for your piece'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 15),
                                child: Text(
                                  copy.t(
                                    'نظّف بقطعة قماش ناعمة وجافة. تجنب المنظفات القوية وأشعة الشمس المباشرة لفترات طويلة.',
                                    'Wipe with a soft, dry cloth. Avoid harsh cleaners and prolonged direct sunlight.',
                                  ),
                                  style: const TextStyle(color: Brand.muted),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
  Widget _detail(IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Icon(icon, color: Brand.clay, size: 21),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
      ],
    ),
  );
}
