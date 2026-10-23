import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/brand.dart';
import '../../core/copy.dart';
import '../../core/store_controller.dart';
import '../../domain/models.dart';
import 'furniture_art.dart';

void toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.offset = 20});
  final Widget child;
  final double offset;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, offset * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = 20,
  });
  final Widget child;
  final VoidCallback onTap;
  final double borderRadius;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: GestureDetector(
      onTapDown: (_) => setState(() => pressed = true),
      onTapCancel: () => setState(() => pressed = false),
      onTapUp: (_) => setState(() => pressed = false),
      child: AnimatedScale(
        scale: pressed && !MediaQuery.disableAnimationsOf(context) ? .97 : 1,
        duration: const Duration(milliseconds: 140),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            onTap: widget.onTap,
            child: widget.child,
          ),
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.subtitle,
    this.action,
    this.onAction,
  });
  final String title;
  final String? subtitle, action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 27, bottom: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(color: Brand.muted, fontSize: 12),
                ),
            ],
          ),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(27),
            decoration: BoxDecoration(
              color: Brand.clay.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 39, color: Brand.clay),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 9),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Brand.muted),
          ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: 23),
              child: FilledButton(onPressed: onAction, child: Text(action!)),
            ),
        ],
      ),
    ),
  );
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.store,
    required this.onOpen,
  });
  final Product product;
  final StoreController store;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    final saved = store.favorites.contains(product.id);
    return Pressable(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Hero(
                    tag: 'product-${product.id}',
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: product.color.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: FurnitureArt(
                        kind: product.kind,
                        color: product.color,
                        imageUrl: product.imageUrl,
                      ),
                    ),
                  ),
                ),
                if (product.compareAtMinor != null)
                  PositionedDirectional(
                    start: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Brand.paper,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        copy.t('اختيار مميز', 'GOOD FIND'),
                        style: const TextStyle(
                          color: Brand.ink,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                PositionedDirectional(
                  end: 6,
                  top: 6,
                  child: IconButton(
                    tooltip: copy.t('حفظ في المفضلة', 'Save to favorites'),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      store.toggleFavorite(product.id);
                    },
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Icon(
                        saved
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        key: ValueKey(saved),
                        color: saved ? Brand.clay : Brand.ink,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  end: 10,
                  bottom: 10,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Brand.ink,
                      foregroundColor: Colors.white,
                    ),
                    tooltip: copy.t('أضف للحقيبة', 'Add to bag'),
                    onPressed: product.stock < 1
                        ? null
                        : () async {
                            final added = await store.add(product);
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
                    icon: const Icon(Icons.add_rounded, size: 22),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            copy.category(product.category),
            style: const TextStyle(
              color: Brand.muted,
              fontSize: 10,
              letterSpacing: .3,
            ),
          ),
          Text(
            product.name(copy.ar),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                copy.money(product.priceMinor),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (product.compareAtMinor != null)
                Text(
                  copy.money(product.compareAtMinor!),
                  style: const TextStyle(
                    color: Brand.muted,
                    fontSize: 10,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProductGrid extends StatelessWidget {
  const ProductGrid({
    super.key,
    required this.products,
    required this.store,
    required this.onOpen,
  });
  final List<Product> products;
  final StoreController store;
  final void Function(Product) onOpen;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = constraints.maxWidth > 950
          ? 4
          : constraints.maxWidth > 580
          ? 3
          : 2;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: products.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: count,
          crossAxisSpacing: 16,
          mainAxisSpacing: 24,
          mainAxisExtent: constraints.maxWidth < 370 ? 266 : 300,
        ),
        itemBuilder: (_, index) => Reveal(
          child: ProductCard(
            product: products[index],
            store: store,
            onOpen: () => onOpen(products[index]),
          ),
        ),
      );
    },
  );
}

class PriceRow extends StatelessWidget {
  const PriceRow(this.label, this.value, {super.key, this.bold = false});
  final String label, value;
  final bool bold;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? null : Brand.muted,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              fontSize: bold ? 17 : 13,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            fontSize: bold ? 17 : 13,
          ),
        ),
      ],
    ),
  );
}

/// Builds only visible catalog cards; a large catalog no longer lays out every item.
class ProductSliverGrid extends StatelessWidget {
  const ProductSliverGrid({
    super.key,
    required this.products,
    required this.store,
    required this.onOpen,
  });
  final List<Product> products;
  final StoreController store;
  final void Function(Product) onOpen;
  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.crossAxisExtent;
      return SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: width > 950
              ? 4
              : width > 580
              ? 3
              : 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 24,
          mainAxisExtent: width < 370 ? 266 : 300,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => Reveal(
            key: ValueKey(products[index].id),
            child: ProductCard(
              product: products[index],
              store: store,
              onOpen: () => onOpen(products[index]),
            ),
          ),
          childCount: products.length,
        ),
      );
    },
  );
}
