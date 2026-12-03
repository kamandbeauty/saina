# شیرینی‌چین ساینا
نسخهٔ مستقل جورچین سه‌تایی ساینا. بازی مستقیماً با منوی فارسی جورچین باز می‌شود و نقشه، کاراکتر، داستان و خریدِ وسایل عمارت بخشی از این نسخه نیستند.

- سه پس‌زمینهٔ تصویری با الهام از تخت جمشید، پاسارگاد و نقش رستم؛ هر مرحله منظرهٔ بعدی را نشان می‌دهد. [منابع و طراحی منظره‌ها](docs/iranian-heritage-backgrounds.md)
- ۱۵۰ مرحلهٔ اصلی و مرحله‌های تکمیلی روی برد ۱۰ ستون × ۹ ردیف، با حفظ مهره‌ها و موانع هر مرحله
- انتخاب مرحله، قفل مراحل آینده، تکرار مراحلِ کامل‌شده و ادامه از آخرین حرکت ذخیره‌شده؛ ذخیره‌های ۷×۷ به برد تازه منتقل می‌شوند
- پنل‌های گرافیکی در لبه‌های صفحه؛ شمارهٔ مرحله و حرکت‌های مانده در چپ و چکش و دستِ جابه‌جایی آزاد در ابتدای پنل راست
- راهنمای متحرکِ جابه‌جایی دو مهره پس از پنج ثانیه بی‌حرکتی؛ فیتیلهٔ بمب روی برد روشن و متحرک است
- مهره‌های تازه با ظاهر سه‌بعدی و قدرتی‌های بازطراحی‌شده؛ قوانین و دسته‌بندی رنگ مهره‌ها ثابت مانده‌اند
- جعبهٔ چوبی در ضربهٔ اول نیمه‌شکسته می‌شود و در ضربهٔ دوم خرد می‌شود.
- موشک افقی و عمودی با رد آتش، بمب با انفجار و اخگر و دود، و پنل‌های جانبی با نصف عرض قبلی.
- شناسهٔ نصب اندروید مستقل: `ir.emaratsaina.puzzle`. فایل ذخیره: `user://saina-puzzle.cfg`

## اجرا و خروجی گرفتن
پروژه را در Godot 4.7.2 باز کنید یا `godot --path .` را اجرا کنید. برای خروجی آزمایشی Android ARM64 از پیش‌تنظیم **Android Puzzle** استفاده کنید. خروجی فقط صحنهٔ اصلی جورچین و وابستگی‌هایش را بسته‌بندی می‌کند؛ فایل‌های قدیمی مرتبط با عمارت، حتی اگر در تاریخچهٔ شاخه باشند، داخل برنامه وارد نمی‌شوند.

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/test_puzzle_only.gd -- --saina-test
godot --headless --path . --script res://tests/test_power_fx.gd -- --saina-test
godot --headless --path . --script res://tests/test_wooden_crates.gd -- --saina-test
godot --headless --path . --script res://tests/test_rectangular_board.gd
godot --headless --path . --script res://tests/test_wide_level_migration.gd -- --saina-test
godot --headless --path . --script res://tests/test_premium_hud.gd -- --saina-test
godot --headless --path . --script res://tests/test_bomb_fuse.gd -- --saina-test
godot --headless --path . --script res://tests/test_idle_hint.gd -- --saina-test
godot --headless --path . --script res://tests/test_heritage_backgrounds.gd -- --saina-test
godot --headless --path . --export-debug "Android Puzzle" Saina-Puzzle.apk
```

## طراحی مهره‌ها
مهره‌های استاندارد در `assets/candy-v6` و قدرتی‌ها در `assets/power-v6` هستند. تصویر پایهٔ مهره‌ها با ابزار داخلی ساخت تصویر و در قالب یک شیت شفاف تولید شد؛ نور از بالای چپ، حجم گردِ سه‌بعدی، بازتاب مشخص و رنگ‌های متمایز برای خوانایی در اندازهٔ حدود ۴۰ پیکسل. [راهنمای ساخت طرح‌ها](docs/premium-game-art.md)

این شاخه از `feat/saina-family-story` جدا شده است؛ شاخهٔ عمارت و بیلدهای دیگر تغییر نکرده‌اند.
