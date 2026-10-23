# Selling and delivering Nookra on Picalica

Checked against Picalica's official help on 23 October 2026. Recheck the linked policies before listing or quoting a buyer.

## What the buyer purchases

Nookra is a customizable, single-store Flutter product: Android/iOS source, web admin source, Firebase rules/indexes, original artwork, and installation documentation. The Picalica buyer is the store owner or their developer. Their shoppers use the resulting branded mobile app; the owner manages catalog, inventory and orders in their private admin panel.

The base purchase supplies downloadable source files and usage rights under Picalica's selected license. It does not automatically create a Firebase project, rebrand the app, publish it to app stores, or provide a managed subscription. Those installation/customization tasks can be agreed as a paid special offer attached to the product.

Official sources: [Buying products](https://support.picalica.com/buying-products), [Creating a special offer](https://support.picalica.com/create-special-offer).

## Branding and deployment for each store

Nookra is the demonstration/product name. A buyer can have their own store name, logo, launcher icons, colors, products and support details. This currently requires code/assets changes and a new app build; there is no self-service white-label generator.

| Item | Store A | Store B |
| --- | --- | --- |
| Customer app | Store A's name and icons | Store B's name and icons |
| Android/iOS identifiers | Unique identifiers for A | Different identifiers for B |
| Signing and store listing | A's signing keys/developer accounts | B's signing keys/developer accounts |
| Firebase | A's separate project | B's separate project |
| Admin panel | A's site and admin account | B's site and admin account |
| Accounts, products and orders | Only A's data | Only B's data |

You maintain the common code and produce separate deployments. The current Nookra demonstration Firebase project and its owner password must never be delivered as a shared backend or reused for buyers. Each merchant controls their own Firebase/developer accounts and ongoing infrastructure costs.

## Repeatable delivery workflow

1. Agree the scope through Picalica: platforms, branding, included features, store submission assistance, support and any additional customization. Do not promise features outside the current product.
2. Obtain the buyer's store name, Arabic/English name, logo, colors, support contact, product content, shipping policy, currency and required payment behavior. Current commerce uses EGP and cash on delivery; other currencies/payment gateways require explicit work.
3. Create a client configuration, keeping owner credentials and signing keys private. Rebrand lib/core/brand.dart, localized brand copy, native app labels, Android applicationId/namespace/activity package, iOS PRODUCT_BUNDLE_IDENTIFIER, and the iOS bundle ID in lib/bootstrap.dart. Replace Android/iOS/web launcher assets. Keep third-party licenses.
4. Register apps in the buyer's own Firebase project. Enable Email/Password Auth, deploy the tested Firestore rules/indexes, seed only that store's initial catalog, and grant a claim to that store's explicitly approved admin account.
5. Build the customer app with that project's platform settings. Build Studio with its Web settings, deploy it to the store's own Hosting site/domain, and authorize that domain in Firebase Auth.
6. Test registration/name persistence, sign-in, checkout, stock, admin updates, cancellation, account deletion and data isolation. Submit a signed Android build under the agreed publisher account. iOS needs a Mac, Apple signing and device verification.
7. Deliver the agreed source/builds, admin URL, securely handed-over credentials, deployment documentation and support scope. Buyers use the admin panel day to day; their shoppers install the branded app.

For installation and configuration, use [English setup](SETUP.en.md) or [Arabic setup](SETUP.md). tool/package.ps1 removes *.local.json, signing keys, logs and build caches from the downloadable source package.

## Can you sell to multiple clients at once?

Yes: you can license your original base product to multiple buyers and accept separate customization orders, subject to delivery capacity and Picalica's rules. One client's deployment does not prevent another client using their own deployment. You do not transfer ownership of your base code merely by granting a usage license.

Picalica's current commercial license permits repeated use and use in business/client projects. Its personal license is limited to one personal use. A commercial-license buyer may therefore reuse the purchased base in multiple permitted projects; do not advertise a contradictory mandatory new source license per store. Customization/installation labor for each deployment can be quoted separately when requested. Usage rights do not transfer ownership of the original product or grant unrestricted rights to republish/distribute its source as a competing product.

Official source: [Picalica product licenses](https://support.picalica.com/product-license). Keep scope, payments, communication and delivery within Picalica's applicable rules: [Buyer and seller protection](https://picalica.com/pages/warranty).

## If you want a hosted subscription business later

The existing product serves one store per deployment. A single hosted platform with automatic merchant signup, tenant isolation, recurring billing, plans, provisioning, per-store domains, branding builds and centralized operations would require additional architecture. Merely creating more admin accounts in the current project does not isolate merchants: all admins in that project manage the same store.

Do not market the current build as that platform. Start with separate branded installations; a hosted subscription product can be scoped separately if desired.

## ملخص عربي

يمكن بيع أصل المنتج لأكثر من مشترٍ، مع تنفيذ تخصيص وتركيب لكل متجر بعرض خاص داخل بيكاليكا. يحصل صاحب المتجر على اسمه وشعاره وتطبيقه ولوحته ومشروع Firebase مستقل؛ ويستخدم عملاؤه تطبيق المتجر المنشور. لا يحتاج كل متجر لاستخدام اسم نوكرا أو أيقونته.

المنتج الحالي كود قابل للتخصيص لمتجر واحد لكل تركيب، وليس منصة اشتراكات متعددة المتاجر. لا تشارك قاعدة Firebase أو حساب إدارة نوكرا التجريبي بين المشترين. الرخصة التجارية في بيكاليكا تسمح بتكرار الاستخدام في المشاريع المسموحة؛ ويمكن تسعير عمل التركيب والتخصيص المطلوب بشكل مستقل. راجع نص الرخصة وشروط المنصة عند كل تعاقد.
