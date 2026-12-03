# شیرینی‌چین ساینا
نسخهٔ مستقل جورچین سه‌تایی ساینا. بازی مستقیماً با منوی فارسی جورچین باز می‌شود و نقشه، کاراکتر، داستان و خریدِ وسایل عمارت بخشی از این نسخه نیستند.

- ۱۵۰ مرحلهٔ اصلی و مرحله‌های تکمیلی روی برد ۱۰ ستون × ۹ ردیف، با حفظ مهره‌ها و موانع هر مرحله
- انتخاب مرحله، قفل مراحل آینده، تکرار مراحلِ کامل‌شده و ادامه از آخرین حرکت ذخیره‌شده؛ ذخیره‌های ۷×۷ به برد تازه منتقل می‌شوند
- هدف‌های هر مرحله، امتیاز، ستاره، ابزار، جوایز و تنظیمات صدا و لرزش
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
godot --headless --path . --export-debug "Android Puzzle" Saina-Puzzle.apk
```

این شاخه از `feat/saina-family-story` جدا شده است؛ شاخهٔ عمارت و بیلدهای دیگر تغییر نکرده‌اند.
