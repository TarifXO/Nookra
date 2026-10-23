import '../domain/models.dart';

const demoProducts = [
  Product(
    id: 'arc-chair',
    nameAr: 'كرسي آرك',
    nameEn: 'Arc lounge chair',
    category: 'seating',
    priceMinor: 249000,
    compareAtMinor: 289000,
    kind: FurnitureKind.chair,
    colorValue: 0xFFB97550,
    featured: true,
    descriptionAr:
        'زاويتك المفضلة تبدأ هنا. كرسي استرخاء بمنحنيات ناعمة، قماش متين وهيكل من خشب الزان. عرض ٨٢ × عمق ٨٠ × ارتفاع ٧٦ سم.',
    descriptionEn:
        'Your favorite corner starts here. Soft curves, durable woven upholstery and a solid beech frame. 82 W × 80 D × 76 H cm.',
  ),
  Product(
    id: 'cloud-sofa',
    nameAr: 'أريكة كلاود',
    nameEn: 'Cloud two-seater',
    category: 'seating',
    priceMinor: 1299000,
    kind: FurnitureKind.sofa,
    colorValue: 0xFF9AA68C,
    featured: true,
    stock: 6,
    descriptionAr:
        'مساحة للراحة وللحكايات. أريكة بمقعدين ووسائد عميقة وكسوة قابلة للفك. عرض ١٨٠ × عمق ٩٠ × ارتفاع ٧٨ سم.',
    descriptionEn:
        'Made for slow evenings and good company. A deep two-seater with removable upholstery. 180 W × 90 D × 78 H cm.',
  ),
  Product(
    id: 'halo-lamp',
    nameAr: 'مصباح هالو',
    nameEn: 'Halo floor lamp',
    category: 'lighting',
    priceMinor: 185000,
    kind: FurnitureKind.lamp,
    colorValue: 0xFFD2AB72,
    featured: true,
    descriptionAr:
        'ضوء دافئ يغيّر إحساس الغرفة. غطاء من الكتان الطبيعي وقاعدة معدنية مطلية. ارتفاع ١٥٥ سم. اللمبة غير مشمولة.',
    descriptionEn:
        'A little warmth goes a long way. Natural linen shade and powder-coated metal base. 155 cm tall. Bulb sold separately.',
  ),
  Product(
    id: 'pebble-table',
    nameAr: 'طاولة بيبل',
    nameEn: 'Pebble side table',
    category: 'tables',
    priceMinor: 169000,
    compareAtMinor: 199000,
    kind: FurnitureKind.table,
    colorValue: 0xFF9D7351,
    featured: true,
    descriptionAr:
        'تصميم بسيط بملمس طبيعي. طاولة جانبية من خشب البلوط تناسب ركن القراءة أو بجانب الأريكة. قطر ٤٥ × ارتفاع ٤٨ سم.',
    descriptionEn:
        'Quiet design, natural texture. An oak side table for your reading nook or sofa side. 45 cm diameter × 48 cm high.',
  ),
  Product(
    id: 'terra-vase',
    nameAr: 'مزهرية تيرا',
    nameEn: 'Terra ceramic vase',
    category: 'decor',
    priceMinor: 45000,
    kind: FurnitureKind.vase,
    colorValue: 0xFFB56D51,
    featured: true,
    descriptionAr:
        'تفاصيل صغيرة، أثر جميل. مزهرية خزفية بملمس مطفي تناسب الزهور المجففة أو كقطعة مستقلة. ارتفاع ٢٨ سم.',
    descriptionEn:
        'Small details, beautiful impact. Matte ceramic for dried stems or a statement on its own. 28 cm tall.',
  ),
  Product(
    id: 'line-shelf',
    nameAr: 'رفوف لاين',
    nameEn: 'Line open shelf',
    category: 'storage',
    priceMinor: 349000,
    kind: FurnitureKind.shelf,
    colorValue: 0xFFAD875E,
    stock: 8,
    descriptionAr:
        'مكان لكل ما تحب. وحدة رفوف مفتوحة من الخشب الطبيعي بخمس مساحات للكتب والنباتات. عرض ٨٠ × عمق ٣٥ × ارتفاع ١٦٠ سم.',
    descriptionEn:
        'A place for the things you love. Open wood shelving for books, plants and collected objects. 80 W × 35 D × 160 H cm.',
  ),
  Product(
    id: 'olive-chair',
    nameAr: 'كرسي أوليف',
    nameEn: 'Olive accent chair',
    category: 'seating',
    priceMinor: 279000,
    kind: FurnitureKind.chair,
    colorValue: 0xFF6B7965,
    descriptionAr:
        'لون هادئ وحضور مميز. كرسي مريح بكسوة زيتونية وقاعدة من خشب الزان. عرض ٨٢ × عمق ٨٠ × ارتفاع ٧٦ سم.',
    descriptionEn:
        'An earthy accent with a generous seat. Olive upholstery meets solid beech. 82 W × 80 D × 76 H cm.',
  ),
  Product(
    id: 'sand-vase',
    nameAr: 'مزهرية ساند',
    nameEn: 'Sand sculptural vase',
    category: 'decor',
    priceMinor: 59000,
    kind: FurnitureKind.vase,
    colorValue: 0xFFCDBDA2,
    descriptionAr:
        'قطعة خزفية مستوحاة من هدوء الرمال. مصنوعة يدويًا بملمس طبيعي. ارتفاع ٣٢ سم.',
    descriptionEn:
        'Inspired by the stillness of sand. A hand-finished sculptural ceramic with a natural texture. 32 cm tall.',
  ),
];
