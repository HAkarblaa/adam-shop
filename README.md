# آدم شوب (Adam Shop)

متجر مستقل مبني على نفس نظام متجر MEME، باسمه وأيقونته ومنتجاته وحساباته وبياناته الخاصة.

- الموقع: https://hakrb.cc/adam-shop/ (GitHub Pages من فرع `main`).
- الخادم: `https://shop.hakrb.cc` على سيرفر Contabo (لسه ما انبنى؛ سكربتات التجهيز في `deploy/`).
- صفحة وحدة `index.html` للزبائن والإدارة، وإشعارات الجهاز عبر `push-sw.js`.
- كل مفاتيح تخزين المتصفح تبدأ بـ `adamshop:` حتى ما تختلط بيانات آدم شوب ويه متجر MEME على نفس النطاق `hakrb.cc`.

## الاختبارات

```sh
(cd server && npm ci --ignore-scripts)
node tests/features.cjs && node tests/server.cjs && node tests/chat.cjs && node tests/migration.cjs
```

المستودع راح يصير عام حتى يشتغل GitHub Pages: لا تضع أي مفتاح أو كلمة سر داخله.
