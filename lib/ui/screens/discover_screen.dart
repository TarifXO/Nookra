import 'package:flutter/material.dart';
import '../../core/brand.dart';
import '../../core/copy.dart';
import '../../core/store_controller.dart';
import '../../domain/models.dart';
import '../widgets/common.dart';
import '../widgets/furniture_art.dart';

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({
    super.key,
    required this.store,
    required this.onProduct,
  });
  final StoreController store;
  final void Function(Product) onProduct;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 15, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.spa_outlined, size: 15, color: Brand.clay),
                    const SizedBox(width: 7),
                    Text(
                      copy.t('مساحة تشبهك', 'A SPACE THAT FEELS LIKE YOU'),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.7,
                        color: Brand.clay,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  copy.t(
                    'تفاصيل صغيرة،\nحياة أجمل.',
                    'Small details.\nBeautiful living.',
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.headlineLarge?.copyWith(fontSize: 36),
                ),
                const SizedBox(height: 10),
                Text(
                  copy.t(
                    'قطع مختارة بعناية، لبيت تحب العودة إليه.',
                    'Thoughtfully chosen pieces for the place you call home.',
                  ),
                  style: const TextStyle(color: Brand.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Reveal(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 680;
                  return Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9E4D7),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: wide
                        ? Row(
                            children: [
                              Expanded(child: _heroCopy(context)),
                              const Expanded(
                                child: SizedBox(
                                  height: 330,
                                  child: FurnitureArt(
                                    kind: FurnitureKind.sofa,
                                    color: Color(0xFF8A977E),
                                    room: true,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              const SizedBox(
                                height: 224,
                                width: double.infinity,
                                child: FurnitureArt(
                                  kind: FurnitureKind.sofa,
                                  color: Color(0xFF8A977E),
                                  room: true,
                                ),
                              ),
                              _heroCopy(context),
                            ],
                          ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  copy.t('ابدأ من ركنك المفضل', 'Find your favorite corner'),
                  subtitle: copy.t(
                    'لكل مساحة، حكاية',
                    'Every space has a story',
                  ),
                ),
                SizedBox(
                  height: 125,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 5,
                    separatorBuilder: (_, index) => const SizedBox(width: 13),
                    itemBuilder: (_, index) {
                      const categories = [
                        'seating',
                        'lighting',
                        'tables',
                        'decor',
                        'storage',
                      ];
                      const icons = [
                        Icons.chair_alt_outlined,
                        Icons.light_outlined,
                        Icons.table_restaurant_outlined,
                        Icons.yard_outlined,
                        Icons.shelves,
                      ];
                      return Pressable(
                        onTap: () =>
                            store.navigate(1, toCategory: categories[index]),
                        child: SizedBox(
                          width: 83,
                          child: Column(
                            children: [
                              Container(
                                width: 68,
                                height: 66,
                                decoration: BoxDecoration(
                                  color: index == 0
                                      ? Brand.ink
                                      : Brand.clay.withValues(alpha: .08),
                                  borderRadius: BorderRadius.circular(21),
                                ),
                                child: Icon(
                                  icons[index],
                                  size: 29,
                                  color: index == 0 ? Colors.white : Brand.clay,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                copy.category(categories[index]),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SectionTitle(
                  copy.t('أشياء تستحق مكانًا', 'Made for your everyday'),
                  subtitle: copy.t(
                    'اختياراتنا لهذا الموسم',
                    'Our considered edit for the season',
                  ),
                  action: copy.t('عرض الكل', 'View all'),
                  onAction: () => store.navigate(1),
                ),
                if (store.loading)
                  const Padding(
                    padding: EdgeInsets.all(50),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (store.catalogError)
                  EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: copy.t(
                      'تعذر تحميل القطع',
                      'Could not load the collection',
                    ),
                    message: copy.t(
                      'تحقق من اتصالك ثم أعد فتح التطبيق.',
                      'Check your connection and reopen the app.',
                    ),
                  )
                else if (store.products.isEmpty)
                  EmptyState(
                    icon: Icons.chair_outlined,
                    title: copy.t(
                      'المجموعة قادمة قريبًا',
                      'The collection is coming',
                    ),
                    message: copy.t(
                      'نجهّز لك قطعًا مميزة. عد قريبًا.',
                      'We are putting together something special. Check back soon.',
                    ),
                  )
                else
                  ProductGrid(
                    products: store.products
                        .where((p) => p.featured)
                        .take(4)
                        .toList(),
                    store: store,
                    onOpen: onProduct,
                  ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Brand.ink,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.eco_outlined,
                        color: Color(0xFFD4C8A9),
                        size: 38,
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              copy.t(
                                'اختَر أقل. أحِب أكثر.',
                                'Choose less. Love more.',
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              copy.t(
                                'تصاميم تتجاوز المواسم وتعيش معك.',
                                'Considered design that stays with you beyond the season.',
                              ),
                              style: const TextStyle(
                                color: Color(0xFFBDCCBF),
                                fontSize: 12,
                                height: 1.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 24,
                  runSpacing: 14,
                  children: [
                    _promise(
                      Icons.local_shipping_outlined,
                      copy.t('توصيل بعناية', 'Careful delivery'),
                    ),
                    _promise(
                      Icons.verified_outlined,
                      copy.t('قطع مختارة', 'Thoughtfully selected'),
                    ),
                    _promise(
                      Icons.lock_outline,
                      copy.t('طلب آمن', 'Secure ordering'),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroCopy(BuildContext context) {
    final copy = Copy.of(context);
    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy.t('مجموعة الهدوء / ٠١', 'THE SLOW LIVING EDIT / 01'),
            style: const TextStyle(
              color: Brand.clay,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            copy.t(
              'لحظاتك الهادئة،\nتبدأ من هنا.',
              'Make room\nfor slow moments.',
            ),
            style: TextStyle(
              fontFamily: copy.ar ? 'Cairo' : 'DMSans',
              color: Brand.ink,
              fontSize: 27,
              fontWeight: FontWeight.w700,
              height: 1.4,
              letterSpacing: copy.ar ? 0 : -1,
            ),
          ),
          const SizedBox(height: 15),
          FilledButton(
            onPressed: () => store.navigate(1, toCategory: 'seating'),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    copy.t('اكتشف المجموعة', 'Explore the collection'),
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _promise(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 19, color: Brand.clay),
      const SizedBox(width: 7),
      Text(text, style: const TextStyle(fontSize: 11, color: Brand.muted)),
    ],
  );
}
