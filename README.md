# شیرینی‌چین ساینا
نسخهٔ مستقل جورچین سه‌تایی ساینا. بازی مستقیماً با منوی فارسی جورچین باز می‌شود و نقشه، کاراکتر، داستان و خریدِ وسایل عمارت بخشی از این نسخه نیستند.

## فایل‌ها و گزارش‌ها

- [تاریخچهٔ تغییرات نسخه‌های ۱ تا ۲۲](docs/puzzle-changelog.fa.md)
- [فایل نصب و روش بررسی آن](builds/PUZZLE-ANDROID.fa.md)
- [صداگذاری و نمونهٔ نسخهٔ ۲۲](docs/puzzle-sfx-v22.fa.md)
- [طرح فعلی قدرتی‌ها](docs/puzzle-power-v20.fa.md) و [جدول ترکیب قدرتی‌ها](docs/puzzle-combos.md)
- [بازارچه و پاداش‌ها](docs/puzzle-market.md) و [منابع منظره‌های ایران](docs/iranian-heritage-backgrounds.md)

## نسخهٔ فعلی

- برد ۱۰×۹، مسیر نامحدود رو به جلو و پس‌زمینه‌های آثار باستانی ایران. درجهٔ سختی دو مرحلهٔ پیاپی یکی نیست.
- ۱۳ طرح مهرهٔ معمولی؛ در هر مرحله ۵ مدل. قدرتی‌ها شامل موشک افقی و عمودی، بمب، کایت و بمب رنگی هستند. تصاویر انتخاب‌شده به فایل‌های شفاف و سبک تبدیل شده‌اند.
- شیشهٔ موشک و بمب تقریباً مشکی است؛ فیتیله روشن و متحرک است و آتش بیرون از خانه‌های حذف‌شده نمایش داده نمی‌شود.
- پنل‌های روشن با قاب چوبی، چکش و دست؛ راهنمای متحرک پس از ۵ ثانیه بی‌حرکتی. یخ، شن سیاه، عسل و صندوق چوبی در مراحل معرفی می‌شوند.
- قبل از شروع هر مرحله، در صورت داشتن موجودی، از کایت، بمب و موشک هرکدام حداکثر یکی انتخاب می‌شود. بازیِ ذخیره‌شده دوباره از موجودی کم نمی‌کند.
- سکه برای حرکت اضافه، الماس برای رد کردن مرحله و ستاره برای نتیجهٔ برد. خرید واقعی بازارچه هنوز فعال نیست.
- شناسهٔ نمونهٔ اندروید: `ir.emaratsaina.puzzle.test`. ذخیرهٔ این نسخه با عمارت جداست (`user://saina-puzzle.cfg`).

## اجرا و خروجی گرفتن
پروژه را در Godot 4.7.2 باز کنید یا `godot --path .` را اجرا کنید. برای خروجی آزمایشی Android ARM64 از پیش‌تنظیم **Android Puzzle** استفاده کنید. خروجی فقط صحنهٔ اصلی جورچین و وابستگی‌هایش را بسته‌بندی می‌کند؛ فایل‌های قدیمی مرتبط با عمارت، حتی اگر در تاریخچهٔ شاخه باشند، داخل برنامه وارد نمی‌شوند.

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/test_puzzle_only.gd -- --saina-test
godot --headless --path . --script res://tests/test_power_fx.gd -- --saina-test
godot --headless --path . --script res://tests/test_puzzle_foley.gd -- --saina-test
godot --headless --path . --script res://tests/test_power_icon_art.gd -- --saina-test
godot --headless --fixed-fps 30 --path . --script res://tests/test_combo_landing.gd -- --saina-test
godot --headless --path . --script res://tests/test_power_pair_matrix.gd -- --saina-test
godot --headless --path . --script res://tests/test_wooden_crates.gd -- --saina-test
godot --headless --path . --script res://tests/test_rectangular_board.gd
godot --headless --path . --script res://tests/test_wide_level_migration.gd -- --saina-test
godot --headless --path . --script res://tests/test_premium_hud.gd -- --saina-test
godot --headless --path . --script res://tests/test_bomb_fuse.gd -- --saina-test
godot --headless --path . --script res://tests/test_idle_hint.gd -- --saina-test
godot --headless --path . --script res://tests/test_heritage_backgrounds.gd -- --saina-test
godot --headless --path . --script res://tests/test_honey_board.gd
godot --headless --path . --script res://tests/test_intro_campaign.gd -- --saina-test
godot --headless --path . --script res://tests/test_puzzle_reward_bank.gd
godot --headless --path . --script res://tests/test_combo_progression.gd -- --saina-test
godot --headless --path . --script res://tests/test_full_board_blast.gd
godot --headless --path . --script res://tests/test_mega_bomb_presentation.gd -- --saina-test
godot --headless --path . --script res://tests/test_icon_rails.gd -- --saina-test
godot --headless --path . --script res://tests/test_frost_and_sand_board.gd
godot --headless --path . --script res://tests/test_endless_progression.gd -- --saina-test
godot --headless --path . --script res://level-test.gd -- --intro-only --attempts=8
godot --headless --path . --export-debug "Android Puzzle" Saina-Puzzle.apk
```

## طراحی مهره‌ها
مهره‌های استاندارد در [assets/candy-v6](assets/candy-v6) و قدرتی‌های این نسخه در [assets/power-v20](assets/power-v20) هستند؛ بمب مشکی از [نسخهٔ ۱۹](assets/power-v19) حفظ شده است. اسکریپت‌های استخراج و تولید در [tools](tools) قرار دارند.

این شاخه از `feat/saina-family-story` جدا شده است؛ شاخهٔ عمارت و بیلدهای دیگر تغییر نکرده‌اند.
