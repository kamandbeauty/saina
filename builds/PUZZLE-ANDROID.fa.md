# فایل نصب شیرینی‌چین، نسخهٔ ۱۸

- **[صفحهٔ فایل APK در همین شاخه](Saina-Puzzle-v18-Glass-arm64.apk)**
- [دانلود مستقیم فایل APK](https://raw.githubusercontent.com/kamandbeauty/saina/refs/heads/feat/saina-puzzle-only/builds/Saina-Puzzle-v18-Glass-arm64.apk)
- [گزارش فارسی تغییرات نسخه‌های ۱ تا ۱۸](../docs/puzzle-changelog.fa.md)

این فایل همان خروجی آزمایشی امضاشدهٔ نسخهٔ ۱۸ (کد نسخه `18`، نام نسخه `1.16-glass-studio`) برای **Android ARM64** است. شناسهٔ نصب آن `ir.emaratsaina.puzzle.test` و حداقل نسخهٔ اندروید ۷.۰ (API 24) است. امضا و یکپارچگی فایل بررسی شده‌اند؛ نصب روی گوشی واقعی تأیید نشده است. APK قدیمیِ «عمارت ساینا» در همین پوشه، نسخهٔ این جورچین نیست.

هش SHA-256 فایل:

```text
2fd97a8cac5f574c53507f41d13170f1bddc441175082e8392ead6d098766b63
```

برای بررسی پس از دانلود، در لینوکس `sha256sum Saina-Puzzle-v18-Glass-arm64.apk` و در ویندوز `Get-FileHash .\Saina-Puzzle-v18-Glass-arm64.apk -Algorithm SHA256` را اجرا کنید. آزمون امضا با `apksigner verify --verbose` انجام می‌شود.

اگر کار ساخت فایل تک‌تکه هنوز تمام نشده باشد، نسخهٔ اولیه به صورت قطعه‌های شماره‌دار در `builds/apk-v18-parts` همین شاخه است. در پوشهٔ اصلی مخزن روی لینوکس یا Git Bash می‌توانید همان فایل امضاشده را بدون بیلد یا امضای دوباره جمع کنید:

```sh
cat builds/apk-v18-parts/part-* > Saina-Puzzle-v18-Glass-arm64.apk
sha256sum -c builds/apk-v18-parts/SHA256SUMS
```

در انتشارهای بعدی، APK، گزارش تغییرات و منابع بازی را در همین شاخه کنار هم نگه دارید. کلید امضا نباید وارد مخزن شود.
