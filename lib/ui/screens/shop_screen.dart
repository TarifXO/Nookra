import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/brand.dart';
import '../../core/copy.dart';
import '../../core/store_controller.dart';
import '../../domain/models.dart';
import '../widgets/common.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.store,
    required this.onProduct,
    this.saved = false,
  });
  final StoreController store;
  final void Function(Product) onProduct;
  final bool saved;
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late final search = TextEditingController(text: widget.store.search);
  Timer? _searchDebounce;
  @override
  void dispose() {
    _searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context), store = widget.store;
    final products = widget.saved
        ? store.products.where((p) => store.favorites.contains(p.id)).toList()
        : store.filtered;
    return CustomScrollView(
      key: PageStorageKey(widget.saved ? 'saved-scroll' : 'catalog-scroll'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.saved
                      ? copy.t('قطع قريبة لقلبك', 'Keep your favorites close')
                      : copy.t('مساحتك، على ذوقك.', 'Your space. Your way.'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 7),
                Text(
                  widget.saved
                      ? copy.t(
                          'كل ما أحببته، في مكان واحد.',
                          'All the pieces you love, in one place.',
                        )
                      : copy.t(
                          'اكتشف قطعًا تضيف معنى لكل ركن.',
                          'Discover something for every corner.',
                        ),
                  style: const TextStyle(color: Brand.muted),
                ),
                const SizedBox(height: 23),
                if (!widget.saved) ...[
                  TextField(
                    controller: search,
                    onChanged: (value) {
                      _searchDebounce?.cancel();
                      _searchDebounce = Timer(
                        const Duration(milliseconds: 150),
                        () => store.setSearch(value),
                      );
                    },
                    decoration: InputDecoration(
                      hintText: copy.t(
                        'ابحث عن قطعة، أو فكرة…',
                        'Search pieces, find possibilities…',
                      ),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                        tooltip: copy.t('مسح البحث', 'Clear search'),
                        onPressed: () {
                          _searchDebounce?.cancel();
                          search.clear();
                          store.setSearch('');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 6,
                      separatorBuilder: (_, index) => const SizedBox(width: 9),
                      itemBuilder: (_, index) {
                        const categories = [
                          'all',
                          'seating',
                          'lighting',
                          'tables',
                          'decor',
                          'storage',
                        ];
                        return ChoiceChip(
                          label: Text(copy.category(categories[index])),
                          selected: store.category == categories[index],
                          onSelected: (_) =>
                              store.setCategory(categories[index]),
                          showCheckmark: false,
                          selectedColor: Brand.ink,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            color: store.category == categories[index]
                                ? Colors.white
                                : null,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          products.length.toString() +
                              copy.t(' قطعة مختارة', ' considered pieces'),
                          style: const TextStyle(
                            color: Brand.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: copy.t('ترتيب القطع', 'Sort pieces'),
                        onSelected: store.setSort,
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'curated',
                            child: Text(copy.t('اختياراتنا', 'Our edit')),
                          ),
                          PopupMenuItem(
                            value: 'low',
                            child: Text(
                              copy.t('السعر: من الأقل', 'Price: low to high'),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'high',
                            child: Text(
                              copy.t('السعر: من الأعلى', 'Price: high to low'),
                            ),
                          ),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              const Icon(Icons.sort_rounded, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                copy.t('ترتيب', 'Sort'),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: copy.t('تصفية السعر', 'Price filter'),
                        onPressed: () => _filters(context),
                        icon: const Icon(Icons.tune_rounded, size: 20),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                if (store.loading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(60),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (store.catalogError)
                  EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: copy.t(
                      'المتجر غير متاح الآن',
                      'The shop is temporarily unavailable',
                    ),
                    message: copy.t(
                      'تحقق من الاتصال وحاول مجددًا.',
                      'Check your connection and try again.',
                    ),
                  )
                else if (products.isEmpty)
                  EmptyState(
                    icon: widget.saved
                        ? Icons.favorite_border
                        : Icons.search_off,
                    title: widget.saved
                        ? copy.t(
                            'مساحة لأشيائك المفضلة',
                            'A place for your favorites',
                          )
                        : copy.t('لم نجد قطعة مطابقة', 'No pieces found'),
                    message: widget.saved
                        ? copy.t(
                            'اضغط على القلب لحفظ القطع التي تحبها.',
                            'Tap the heart on any piece to save it here.',
                          )
                        : copy.t(
                            'جرّب كلمة أخرى أو أعد ضبط الفلاتر.',
                            'Try another search or reset your filters.',
                          ),
                    action: widget.saved
                        ? copy.shop
                        : copy.t('إعادة الضبط', 'Reset filters'),
                    onAction: () {
                      search.clear();
                      store.resetFilters();
                      store.navigate(1);
                    },
                  ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        if (!store.loading && !store.catalogError && products.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 25),
            sliver: ProductSliverGrid(
              products: products,
              store: store,
              onOpen: widget.onProduct,
            ),
          ),
      ],
    );
  }

  void _filters(BuildContext context) {
    final copy = Copy.of(context), store = widget.store;
    var value = store.maxPriceMinor.toDouble();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(25, 10, 25, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                copy.t('اعثر على القطعة المناسبة', 'Find your perfect piece'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              Text(
                copy.t('السعر حتى ', 'Price up to ') +
                    copy.money(value.toInt()),
              ),
              Slider(
                min: 50000,
                max: 2000000,
                divisions: 39,
                value: value,
                onChanged: (v) => setSheet(() => value = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    store.setMaxPrice(value.toInt());
                    Navigator.pop(context);
                  },
                  child: Text(copy.t('عرض النتائج', 'Show results')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
