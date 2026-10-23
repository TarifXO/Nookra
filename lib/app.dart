import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/brand.dart';
import 'core/copy.dart';
import 'core/store_controller.dart';
import 'domain/models.dart';
import 'ui/screens/account_screen.dart';
import 'ui/screens/bag_screen.dart';
import 'ui/screens/discover_screen.dart';
import 'ui/screens/product_screen.dart';
import 'ui/screens/shop_screen.dart';
import 'ui/theme.dart';

class NookraApp extends StatelessWidget {
  const NookraApp({super.key, required this.store});
  final StoreController store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, child) => MaterialApp(
      title: Brand.name,
      debugShowCheckedModeBanner: false,
      locale: store.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: nookraTheme(false, store.arabic),
      darkTheme: nookraTheme(true, store.arabic),
      themeMode: store.dark ? ThemeMode.dark : ThemeMode.light,
      home: StoreShell(store: store),
    ),
  );
}

class StoreShell extends StatelessWidget {
  const StoreShell({super.key, required this.store});
  final StoreController store;
  void _open(BuildContext context, Product product) => Navigator.push(
    context,
    PageRouteBuilder<void>(
      pageBuilder: (_, animation, secondary) =>
          ProductScreen(product: product, store: store),
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      transitionsBuilder: (_, animation, secondary, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context),
        wide = MediaQuery.sizeOf(context).width >= 1050;
    final screens = [
      DiscoverScreen(store: store, onProduct: (p) => _open(context, p)),
      ShopScreen(
        key: const ValueKey('shop'),
        store: store,
        onProduct: (p) => _open(context, p),
      ),
      ShopScreen(
        key: const ValueKey('saved'),
        store: store,
        saved: true,
        onProduct: (p) => _open(context, p),
      ),
      BagScreen(store: store),
      AccountScreen(store: store),
    ];
    final labels = [copy.home, copy.shop, copy.saved, copy.bag, copy.account];
    const icons = [
      Icons.explore_outlined,
      Icons.grid_view_rounded,
      Icons.favorite_border_rounded,
      Icons.shopping_bag_outlined,
      Icons.person_outline_rounded,
    ];
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && store.tab != 0) store.navigate(0);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 74,
          titleSpacing: 24,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 33,
                height: 33,
                decoration: BoxDecoration(
                  color: Brand.ink,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  color: Color(0xFFF0E8D4),
                  size: 22,
                ),
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  copy.ar ? Brand.nameAr : Brand.name.toLowerCase(),
                  style: TextStyle(
                    fontFamily: copy.ar ? 'Cairo' : 'DMSans',
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: copy.ar ? 0 : -1.5,
                  ),
                ),
              ),
              if (store.demo && MediaQuery.sizeOf(context).width >= 400)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Brand.clay.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      copy.t('معاينة', 'DEMO'),
                      style: const TextStyle(
                        color: Brand.clay,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: copy.t('تغيير اللغة', 'Change language'),
              onPressed: store.toggleLanguage,
              icon: const Icon(Icons.translate_rounded, size: 21),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 18),
              child: IconButton(
                tooltip: copy.bag,
                onPressed: () => store.navigate(3),
                icon: Badge(
                  isLabelVisible: store.cartCount > 0,
                  label: Text(store.cartCount.toString()),
                  child: const Icon(Icons.shopping_bag_outlined, size: 22),
                ),
              ),
            ),
          ],
        ),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              NavigationRail(
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                extended: true,
                minExtendedWidth: 195,
                selectedIndex: store.tab,
                onDestinationSelected: store.navigate,
                destinations: List.generate(
                  5,
                  (i) => NavigationRailDestination(
                    icon: Icon(icons[i], size: 21),
                    label: Text(labels[i]),
                  ),
                ),
              ),
            if (wide) const VerticalDivider(width: 1),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    child: KeyedSubtree(
                      key: ValueKey(store.tab),
                      child: screens[store.tab],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                height: 77,
                selectedIndex: store.tab,
                onDestinationSelected: store.navigate,
                backgroundColor: Theme.of(context).colorScheme.surface,
                indicatorColor: Brand.clay.withValues(alpha: .13),
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (states) => TextStyle(
                    fontSize: 10,
                    fontWeight: states.contains(WidgetState.selected)
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
                destinations: List.generate(
                  5,
                  (i) => NavigationDestination(
                    icon: i == 3
                        ? Badge(
                            isLabelVisible: store.cartCount > 0,
                            label: Text(store.cartCount.toString()),
                            child: Icon(icons[i], size: 22),
                          )
                        : Icon(icons[i], size: 22),
                    label: labels[i],
                  ),
                ),
              ),
      ),
    );
  }
}
