import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/brand.dart';
import 'core/copy.dart';
import 'core/store_controller.dart';
import 'domain/models.dart';
import 'ui/screens/account_screen.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/merchant_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/common.dart';
import 'ui/widgets/furniture_art.dart';

class NookraAdminApp extends StatelessWidget {
  const NookraAdminApp({super.key, required this.store});
  final StoreController store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, child) => MaterialApp(
      title: 'Nookra Studio',
      debugShowCheckedModeBanner: false,
      locale: store.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: nookraTheme(false, store.arabic),
      darkTheme: nookraTheme(true, store.arabic),
      themeMode: store.dark ? ThemeMode.dark : ThemeMode.light,
      home: _AdminShell(store: store),
    ),
  );
}

class _AdminShell extends StatefulWidget {
  const _AdminShell({required this.store});
  final StoreController store;
  @override
  State<_AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<_AdminShell> {
  int page = 0;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context), store = widget.store;
    if (store.identity == null) {
      return AuthScreen(store: store, admin: true);
    }
    if (!store.isMerchant) {
      return Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: EmptyState(
              icon: Icons.storefront_outlined,
              title: copy.t(
                'أهلًا بك في نوكرا ستوديو',
                'Welcome to Nookra Studio',
              ),
              message: store.identity == null
                  ? copy.t(
                      'سجّل الدخول بحساب إدارة المتجر للمتابعة.',
                      'Sign in with your merchant account to continue.',
                    )
                  : copy.t(
                      'هذا الحساب لا يملك صلاحية الإدارة. اطلب من مالك المشروع منح صلاحية التاجر.',
                      'This account has no merchant permission. Ask the project owner to grant access.',
                    ),
              action: store.identity == null
                  ? copy.t('تسجيل الدخول', 'Sign in')
                  : copy.t('تغيير الحساب', 'Switch account'),
              onAction: () async {
                if (store.identity != null) {
                  await store.signOut();
                }
                if (!context.mounted) {
                  return;
                }
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => AuthScreen(store: store, admin: true),
                  ),
                );
              },
            ),
          ),
        ),
      );
    }
    final wide = MediaQuery.sizeOf(context).width >= 950;
    final titles = [
      copy.t('نظرة عامة', 'Overview'),
      copy.t('المنتجات والمخزون', 'Products & inventory'),
      copy.t('إدارة الطلبات', 'Order management'),
      copy.t('إعدادات المتجر', 'Store preferences'),
    ];
    const icons = [
      Icons.space_dashboard_outlined,
      Icons.chair_outlined,
      Icons.inventory_2_outlined,
      Icons.tune_rounded,
    ];
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text('Nookra Studio'),
              actions: [
                IconButton(
                  tooltip: copy.t('تغيير اللغة', 'Change language'),
                  onPressed: store.toggleLanguage,
                  icon: const Icon(Icons.translate),
                ),
              ],
            ),
      body: Row(
        children: [
          if (wide)
            Container(
              width: 244,
              color: Brand.ink,
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(27, 34, 27, 4),
                      child: Row(
                        children: [
                          Icon(
                            Icons.spa_outlined,
                            color: Color(0xFFE9DDC2),
                            size: 29,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'nookra',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              color: Colors.white,
                              fontSize: 29,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        29,
                        0,
                        29,
                        35,
                      ),
                      child: Text(
                        copy.t(
                          'ستوديو إدارة المتجر',
                          'STORE MANAGEMENT STUDIO',
                        ),
                        style: const TextStyle(
                          color: Color(0xFFB3C8B7),
                          fontSize: 10,
                          letterSpacing: 1.7,
                        ),
                      ),
                    ),
                    ...List.generate(
                      4,
                      (index) => Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 5,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            selected: index == page,
                            selectedTileColor: Colors.white.withValues(
                              alpha: .11,
                            ),
                            leading: Icon(
                              icons[index],
                              color: index == page
                                  ? const Color(0xFFE8D7B8)
                                  : const Color(0xFFADC2B2),
                              size: 22,
                            ),
                            title: Text(
                              titles[index],
                              style: TextStyle(
                                fontSize: 12,
                                color: index == page
                                    ? Colors.white
                                    : const Color(0xFFBDCCBF),
                              ),
                            ),
                            onTap: () => setState(() => page = index),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.all(23),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.demo
                                ? copy.t('مساحة تجريبية', 'DEMO WORKSPACE')
                                : copy.t('متجرك متصل', 'YOUR CONNECTED STORE'),
                            style: const TextStyle(
                              color: Color(0xFFD5BA96),
                              fontSize: 10,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            store.identity!.email,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFB3C8B7),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: store.signOut,
                            icon: const Icon(Icons.logout, size: 17),
                            label: Text(copy.t('تسجيل الخروج', 'Sign out')),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                if (wide)
                  Container(
                    height: 88,
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: Theme.of(context).dividerColor,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                copy.t(
                                  'مساحتك لإدارة كل التفاصيل',
                                  'YOUR SPACE TO KEEP THINGS IN ORDER',
                                ),
                                style: const TextStyle(
                                  color: Brand.muted,
                                  fontSize: 9,
                                  letterSpacing: 1.6,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                titles[page],
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ],
                          ),
                        ),
                        if (store.demo)
                          Chip(
                            label: Text(
                              copy.t('بيانات تجريبية', 'Demo data'),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        const SizedBox(width: 12),
                        IconButton(
                          tooltip: copy.t('تغيير اللغة', 'Change language'),
                          onPressed: store.toggleLanguage,
                          icon: const Icon(Icons.translate_rounded, size: 20),
                        ),
                        IconButton(
                          tooltip: copy.t('تغيير المظهر', 'Change appearance'),
                          onPressed: store.toggleDark,
                          icon: Icon(
                            store.dark
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    child: KeyedSubtree(
                      key: ValueKey(page),
                      child: switch (page) {
                        0 => _Overview(
                          store: store,
                          onNavigate: (value) => setState(() => page = value),
                        ),
                        1 => _Inventory(store: store),
                        2 => _AdminOrders(store: store),
                        _ => _AdminPreferences(store: store),
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: page,
              onDestinationSelected: (value) => setState(() => page = value),
              destinations: List.generate(
                4,
                (index) => NavigationDestination(
                  icon: Icon(icons[index]),
                  label: titles[index],
                ),
              ),
            ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.store, required this.onNavigate});
  final StoreController store;
  final ValueChanged<int> onNavigate;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context), orders = store.merchantOrders;
    final pending = orders
        .where((o) => o.status == 'placed' || o.status == 'confirmed')
        .length;
    final revenue = orders
        .where((o) => o.status == 'delivered')
        .fold<int>(0, (sum, o) => sum + o.totalMinor);
    final low = store.managedProducts.where((p) => p.stock <= 3).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.t(
                        'مرحبًا، لنصنع يومًا جميلًا.',
                        'A good day starts here.',
                      ),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      copy.t(
                        'قرارات أوضح، ومتجر في أفضل حال.',
                        'A clearer picture of your considered little store.',
                      ),
                      style: const TextStyle(color: Brand.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          LayoutBuilder(
            builder: (context, box) {
              final count = box.maxWidth > 850
                  ? 4
                  : box.maxWidth > 450
                  ? 2
                  : 1;
              final cards = [
                _Metric(
                  copy.t('الطلبات المستلمة', 'Orders received'),
                  orders.length.toString(),
                  Icons.shopping_bag_outlined,
                  Brand.ink,
                ),
                _Metric(
                  copy.t('إيراد الطلبات المُسلّمة', 'Delivered revenue'),
                  copy.money(revenue),
                  Icons.payments_outlined,
                  Brand.clay,
                ),
                _Metric(
                  copy.t('بانتظار التجهيز', 'To prepare'),
                  pending.toString(),
                  Icons.inventory_outlined,
                  const Color(0xFF8E9470),
                ),
                _Metric(
                  copy.t('قطع نشطة', 'Active pieces'),
                  store.managedProducts
                      .where((p) => p.active)
                      .length
                      .toString(),
                  Icons.chair_outlined,
                  const Color(0xFF9E8773),
                ),
              ];
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: count,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: count == 1 ? 2.6 : 1.8,
                children: cards,
              );
            },
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(23),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(23),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.t('حركة الطلبات خلال ٧ أيام', 'Your last 7 days'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 5),
                Text(
                  copy.t('عدد الطلبات حسب اليوم', 'Orders placed each day'),
                  style: const TextStyle(color: Brand.muted, fontSize: 11),
                ),
                const SizedBox(height: 22),
                SizedBox(height: 150, child: _OrderChart(orders: orders)),
                const SizedBox(height: 15),
                Text(
                  copy.t(
                    'الإحصاءات مبنية على آخر ١٠٠ طلب متاح.',
                    'Metrics are based on the latest 100 available orders.',
                  ),
                  style: const TextStyle(color: Brand.muted, fontSize: 10),
                ),
              ],
            ),
          ),
          SectionTitle(
            copy.t('آخر الحكايات', 'The latest orders'),
            action: copy.t('كل الطلبات', 'All orders'),
            onAction: () => onNavigate(2),
          ),
          if (store.ordersError)
            Text(copy.t('تعذر تحميل الطلبات.', 'Orders could not be loaded.'))
          else if (orders.isEmpty)
            EmptyState(
              icon: Icons.inventory_2_outlined,
              title: copy.t('جاهزون لأول طلب', 'Ready for your first order'),
              message: copy.t(
                'سيظهر نشاط المتجر الحقيقي هنا.',
                'Real store activity will appear here.',
              ),
            )
          else
            ...orders.take(5).map((order) => OrderTile(order: order)),
          if (low.isNotEmpty) ...[
            SectionTitle(copy.t('تستحق انتباهك', 'A little attention needed')),
            ...low.map(
              (p) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.warning_amber_rounded,
                  color: Brand.clay,
                ),
                title: Text(p.name(copy.ar)),
                subtitle: Text(
                  copy.t('المتبقي: ', 'Remaining: ') + p.stock.toString(),
                ),
                trailing: TextButton(
                  onPressed: () => onNavigate(1),
                  child: Text(copy.t('إدارة المخزون', 'Manage stock')),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.icon, this.color);
  final String label, value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).dividerColor),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: color),
        const Spacer(),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Brand.muted)),
      ],
    ),
  );
}

class _OrderChart extends StatelessWidget {
  const _OrderChart({required this.orders});
  final List<StoreOrder> orders;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context), now = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day - 6 + i),
    );
    final counts = days
        .map(
          (day) => orders
              .where(
                (o) =>
                    o.createdAt.year == day.year &&
                    o.createdAt.month == day.month &&
                    o.createdAt.day == day.day,
              )
              .length,
        )
        .toList();
    final maxCount = math.max(1, counts.reduce(math.max));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(
        7,
        (i) => Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                counts[i].toString(),
                style: const TextStyle(fontSize: 11, color: Brand.muted),
              ),
              const SizedBox(height: 5),
              Container(
                width: 35,
                height: math.max(3, 100 * counts[i] / maxCount),
                decoration: BoxDecoration(
                  color: i == 6 ? Brand.clay : Brand.ink.withValues(alpha: .65),
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                i == 6
                    ? copy.t('اليوم', 'Today')
                    : '${days[i].day}/${days[i].month}',
                style: const TextStyle(color: Brand.muted, fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Inventory extends StatefulWidget {
  const _Inventory({required this.store});
  final StoreController store;
  @override
  State<_Inventory> createState() => _InventoryState();
}

class _InventoryState extends State<_Inventory> {
  String search = '';
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context), store = widget.store;
    final products = store.managedProducts
        .where(
          (p) => ('${p.nameAr} ${p.nameEn}').toLowerCase().contains(
            search.toLowerCase(),
          ),
        )
        .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 20,
            runSpacing: 15,
            children: [
              Text(
                copy.t('مجموعة متجرك', 'Your store collection'),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              FilledButton.icon(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.add_rounded),
                label: Text(copy.t('إضافة قطعة', 'Add a piece')),
              ),
            ],
          ),
          const SizedBox(height: 22),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: TextField(
              onChanged: (value) => setState(() => search = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: copy.t('بحث في المنتجات…', 'Search your products…'),
              ),
            ),
          ),
          const SizedBox(height: 22),
          if (products.isEmpty)
            EmptyState(
              icon: Icons.chair_outlined,
              title: copy.t('لا توجد قطع مطابقة', 'No matching pieces'),
              message: copy.t(
                'أضف قطعة أو غيّر كلمة البحث.',
                'Add a piece or try a different search.',
              ),
            )
          else
            LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: box.maxWidth),
                  child: DataTable(
                    horizontalMargin: 10,
                    columnSpacing: 24,
                    dataRowMinHeight: 82,
                    dataRowMaxHeight: 90,
                    columns: [
                      DataColumn(label: Text(copy.t('القطعة', 'Piece'))),
                      DataColumn(label: Text(copy.t('التصنيف', 'Category'))),
                      DataColumn(label: Text(copy.t('السعر', 'Price'))),
                      DataColumn(label: Text(copy.t('المخزون', 'Stock'))),
                      DataColumn(label: Text(copy.t('منشورة', 'Published'))),
                      DataColumn(label: Text(copy.t('إدارة', 'Manage'))),
                    ],
                    rows: products
                        .map(
                          (p) => DataRow(
                            cells: [
                              DataCell(
                                Row(
                                  children: [
                                    SizedBox(
                                      width: 62,
                                      height: 62,
                                      child: FurnitureArt(
                                        kind: p.kind,
                                        color: p.color,
                                        imageUrl: p.imageUrl,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      p.name(copy.ar),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(
                                Text(
                                  copy.category(p.category),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              DataCell(
                                Text(
                                  copy.money(p.priceMinor),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              DataCell(
                                Text(
                                  p.stock.toString(),
                                  style: TextStyle(
                                    color: p.stock <= 3 ? Brand.clay : null,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              DataCell(
                                Switch(
                                  value: p.active,
                                  onChanged: (active) async {
                                    try {
                                      final data = p.toJson()
                                        ..['active'] = active;
                                      await store.repository.saveProduct(
                                        Product.fromJson(p.id, data),
                                        expectedStock: p.stock,
                                      );
                                    } catch (_) {
                                      if (context.mounted) {
                                        toast(context, copy.genericError);
                                      }
                                    }
                                  },
                                ),
                              ),
                              DataCell(
                                IconButton(
                                  tooltip: copy.t('تعديل القطعة', 'Edit piece'),
                                  onPressed: () => _edit(context, p),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 25),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, [Product? product]) =>
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ProductEditor(store: widget.store, product: product),
        ),
      );
}

class _AdminOrders extends StatefulWidget {
  const _AdminOrders({required this.store});
  final StoreController store;
  @override
  State<_AdminOrders> createState() => _AdminOrdersState();
}

class _AdminOrdersState extends State<_AdminOrders> {
  String status = 'all', search = '';
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context), store = widget.store;
    final orders = store.merchantOrders
        .where(
          (o) =>
              (status == 'all' || o.status == status) &&
              ('${o.id} ${o.address.name} ${o.address.phone}')
                  .toLowerCase()
                  .contains(search.toLowerCase()),
        )
        .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy.t(
              'من أول اختيار، حتى التوصيل.',
              'From a good find to a happy home.',
            ),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 22),
          TextField(
            onChanged: (value) => setState(() => search = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: copy.t(
                'رقم الطلب، العميل، أو الهاتف…',
                'Order number, customer, or phone…',
              ),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...[
                  'all',
                  'placed',
                  'confirmed',
                  'shipped',
                  'delivered',
                  'cancelled',
                ].map(
                  (value) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 9),
                    child: ChoiceChip(
                      label: Text(
                        value == 'all' ? copy.all : copy.status(value),
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: status == value,
                      onSelected: (_) => setState(() => status = value),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (store.ordersError)
            Text(copy.t('تعذر تحميل الطلبات.', 'Orders could not be loaded.'))
          else if (orders.isEmpty)
            EmptyState(
              icon: Icons.inventory_2_outlined,
              title: copy.t('لا توجد طلبات هنا بعد', 'No orders here yet'),
              message: copy.t(
                'ستظهر الطلبات المطابقة عند وصولها.',
                'Matching orders will appear as they arrive.',
              ),
            )
          else
            ...orders.map(
              (order) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 8,
                      bottom: 6,
                    ),
                    child: Text(
                      '${order.address.name} · ${order.address.phone}',
                      style: const TextStyle(color: Brand.muted, fontSize: 12),
                    ),
                  ),
                  OrderTile(
                    order: order,
                    onStatus: (value) async {
                      try {
                        await store.repository.updateOrderStatus(
                          order.id,
                          value,
                        );
                      } catch (_) {
                        if (context.mounted) {
                          toast(
                            context,
                            copy.t(
                              'لا يمكن الانتقال لهذه الحالة. اتبع ترتيب تجهيز الطلب.',
                              'That transition is unavailable. Follow the order stage sequence.',
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminPreferences extends StatelessWidget {
  const _AdminPreferences({required this.store});
  final StoreController store;
  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              copy.t('مساحة عملك، كما تحب.', 'Make your workspace yours.'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 26),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: store.arabic,
              title: Text(copy.t('اللغة العربية', 'Arabic language')),
              onChanged: (_) => store.toggleLanguage(),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: store.dark,
              title: Text(copy.t('المظهر الداكن', 'Dark appearance')),
              onChanged: (_) => store.toggleDark(),
            ),
            const Divider(height: 35),
            _row(copy.t('الهوية', 'Brand'), '${Brand.name} | ${Brand.nameAr}'),
            _row(copy.t('العملة', 'Currency'), Brand.currency),
            _row(
              copy.t('الدفع', 'Payment'),
              copy.t('عند الاستلام', 'Cash on delivery'),
            ),
            _row(
              copy.t('التوصيل', 'Delivery'),
              copy.t(
                '٦٥ ج.م · مجاني من ١٥٠٠ ج.م',
                'EGP 65 · Free from EGP 1,500',
              ),
            ),
            _row(
              copy.t('الوضع', 'Environment'),
              store.demo ? copy.t('تجريبي محلي', 'Local demo') : 'Firebase',
            ),
            _row(copy.t('الدعم', 'Support'), Brand.supportEmail),
            const SizedBox(height: 20),
            Text(
              copy.t(
                'تغيير الهوية وسياسات التسعير يتم من ملفات الإعداد الموثقة لضمان تطابق التطبيق والخادم. راجع دليل التخصيص قبل النشر.',
                'Branding and pricing policies are configured in the documented source settings so the app and server stay consistent. Review the customization guide before publishing.',
              ),
              style: const TextStyle(
                color: Brand.muted,
                fontSize: 12,
                height: 1.8,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: 'Nookra Studio',
                applicationVersion: '0.1.0',
              ),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: Text(copy.t('تراخيص المكتبات', 'Open-source licenses')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(color: Brand.muted, fontSize: 12),
          ),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
      ],
    ),
  );
}
