# Nookra | نوكرا

متجر أثاث وديكور مبني من الصفر باستخدام Flutter وFirebase، بواجهة عربية افتراضيًا ودعم الإنجليزية. هذا مشروع مستقل عن GlowMart.

تصميم هادئ بلون العاج والأخضر والترابي، ورسومات أصلية مرسومة بالكود، وانتقالات بين القطع، وتفاعل لطيف عند الضغط، واحترام إعداد تقليل الحركة في الجهاز.

## التشغيل السريع

يتطلب Flutter 3.44 / Dart 3.12 أو أحدث إصدار مستقر متوافق مع ملف القفل.

~~~powershell
flutter pub get
flutter run
~~~

يفتح التطبيق في وضع المعاينة التجريبي مع بيانات محلية. تظهر شارة «معاينة» في الشاشات المناسبة، ويُذكر وضع المعاينة صراحةً في الحساب والدفع. الطلبات التجريبية ليست طلبات حقيقية.

## ما الذي يتضمنه المشروع؟

- اكتشاف المنتجات، تصنيفات، بحث محلي بالاسم العربي أو الإنجليزي، تصفية السعر وترتيبه.
- تفاصيل المنتج، المفضلة، حقيبة محفوظة على الجهاز، وكود WELCOME10.
- إتمام الطلب بعنوان العميل والدفع عند الاستلام.
- تسجيل الدخول وإنشاء الحساب بالاسم وتعديل الاسم واستعادة كلمة المرور وحذف الحساب.
- سجل الطلبات ومراحل التجهيز والتوصيل.
- مساحة تاجر لإضافة وتعديل المنتجات وصور HTTPS وتحديث الطلبات؛ رفع Storage اختياري بعد الفوترة.
- مراجعة الأسعار والمخزون بقواعد Firestore، معاملات ذرية، ومنع تكرار الطلب عند إعادة المحاولة.
- قواعد Firestore وخيار Storage وApp Check، بيانات تجريبية وأدوات تهيئة التاجر.
- دعم عربي/إنجليزي، اتجاه RTL/LTR، مظهر داكن، واجهات متجاوبة، وخطوط محلية مرخّصة.
- مشروع Android وiOS ومعاينة ويب من قاعدة Flutter واحدة.

## الأدلة

- [التثبيت والربط مع Firebase](docs/SETUP.md)
- [English setup guide](docs/SETUP.en.md)
- [MacBook / iOS and GitHub handoff](docs/MACBOOK_SETUP.md)
- [لوحة تحكم Nookra Studio](docs/ADMIN.md)
- [دليل التخصيص والعمارة](docs/ARCHITECTURE.md)
- [دليل البيع والتخصيص وتسليم نسخة لكل مشترٍ](docs/SELLING_GUIDE.md)
- [دراسة السوق والمقارنة](docs/MARKET_RESEARCH.md)
- [قائمة تجهيز البيع والحدود الحالية](docs/RELEASE_CHECKLIST.md)
- [تراخيص الخطوط والرسومات](THIRD_PARTY_NOTICES.md)
- [تقرير التحقق](docs/VERIFICATION.md)

## التحقق

~~~powershell
flutter analyze
flutter test
cd functions
npm ci
npm test
cd ..
firebase emulators:exec --project demo-nookra --only auth,firestore,functions,storage "npm --prefix functions run test:emulator"
~~~

## قبل البيع أو الإطلاق

يلزم ربط مشروع Firebase يخص المشتري، وتفعيل الخدمات وApp Check، واختبار نسخة حقيقية، وضبط بيانات الدعم والسياسات والهوية والتوقيع. لا تُضمّن بيانات اعتماد خاصة أو حسابات تجريبية عامة في الإنتاج.

المنتج يستخدم الدفع عند الاستلام فقط. لا يتضمن بوابة بطاقات أو اشتراكات أو متاجر متعددة أو تطبيقًا للسائقين. المقصود منتج جاهز للتخصيص لمتجر واحد، وليس منصة SaaS متعددة المستأجرين.

وجود الكود وحده لا يضمن قبول بيكاليكا أو مبيعات مستقبلية؛ راجع قائمة الإصدار قبل رفع المنتج.

## English overview

Nookra is an original Arabic-first home and living commerce app. Flutter provides one client codebase for Android and iOS, with a responsive web preview and an integrated merchant workspace. Firebase Auth and rule-validated Firestore transactions provide live accounts and orders on Spark. Storage uploads and App Check are separately configured options; Cloud Functions are not required by the current client.

Run the default demo without credentials using flutter run. Follow docs/SETUP.en.md for a real Firebase project. This repository contains the deployable backend; a live backend is not provisioned automatically.
