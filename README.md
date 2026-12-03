# شیرینی‌چین ساینا
نسخهٔ مستقل جورچین سه‌تایی ساینا. بازی مستقیماً با منوی فارسی جورچین باز می‌شود و نقشه، کاراکتر، داستان و خریدِ وسایل عمارت بخشی از این نسخه نیستند.

- ۲۰ مرحلهٔ آغازین در سه فصل تخت جمشید، پاسارگاد و نقش رستم بازطراحی شده‌اند؛ چیدمان مرحله‌های ۲۱ تا ۱۵۰ حفظ شده و تعداد حرکت‌ها کمی تنوع دارد. [منابع و طراحی منظره‌ها](docs/iranian-heritage-backgrounds.md)
- مسیر نامحدود و رو به جلو روی برد ۱۰ ستون × ۹ ردیف؛ فقط مرحلهٔ جاری بازی می‌شود و سختی در گروه‌های پنج‌مرحله‌ای بالا و پایین می‌رود.
- یخ جابه‌جاییِ مهرهٔ آن خانه را قفل می‌کند تا با جور شدن یا قدرتی شکسته شود.
- شن سیاه از مرحلهٔ ۶ معرفی می‌شود: به خانه‌های حذف‌شدهٔ متصل پخش می‌شود و باید تمام خانه‌های قابل بازی را بپوشاند.
- عسل روی خانه است، نه روی مهره: با جورکردن یا قدرتی پاک می‌شود و بعد از حرکت عادی که هیچ عسلی پاک نکند، حداکثر به یک خانهٔ کناری پخش می‌شود.
- به‌روزرسانی، مراحل بازشده و امتیازها و سکه‌ها را نگه می‌دارد؛ اگر بازیکن وسط یکی از ۲۰ مرحلهٔ بازطراحی‌شده باشد، همان مرحله از اول شروع می‌شود.
- ادامه از آخرین حرکت ذخیره‌شده و حفظ مراحل گذرانده‌شده هنگام به‌روزرسانی؛ مراحل قبلی قابل بازی مجدد نیستند.
- پنل‌های گرافیکی در لبه‌های صفحه؛ شمارهٔ مرحله و حرکت‌های مانده در چپ و چکش و دستِ جابه‌جایی آزاد در ابتدای پنل راست
- راهنمای متحرکِ جابه‌جایی دو مهره پس از پنج ثانیه بی‌حرکتی؛ فیتیلهٔ بمب روی برد روشن و متحرک است
- نخستین کمبوی دو قدرتی یا زنجیرهٔ سه‌تایی در هر مرحلهٔ جدید و هر دو برد متوالی یک قدرتی به انبار اضافه می‌کنند.
- قبل از شروع، از هر مدل موجود حداکثر یکی انتخاب کنید؛ روی خانه‌های تصادفی مجاز فرود می‌آیند. ادامهٔ مرحله دوباره از انبار کم نمی‌کند.
- دو قدرتی پیش از فعال شدن بالا می‌آیند و با مسیرهای متفاوت به هم می‌رسند. دو بمب به کل برد ضربه می‌زنند؛ یخ و جعبهٔ دولایه همچنان یک لایه کم می‌کنند. شعله پیوسته است اما از محدودهٔ خانه‌های درگیر بیرون نمی‌زند.
- پنل‌های کناری با انتهای گرد و دکمه‌های مربعیِ آیکون‌درشت و بدون نوشته.
- بعد از ۲۰ مرحلهٔ فارس، پس‌زمینه هر ۱۰ مرحله با استان عوض می‌شود: خوزستان، کرمانشاه، کرمان، آذربایجان غربی، سپس فارس.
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
مهره‌های استاندارد در `assets/candy-v6` و قدرتی‌ها در `assets/power-v6` هستند. تصویر پایهٔ مهره‌ها با ابزار داخلی ساخت تصویر و در قالب یک شیت شفاف تولید شد؛ نور از بالای چپ، حجم گردِ سه‌بعدی، بازتاب مشخص و رنگ‌های متمایز برای خوانایی در اندازهٔ حدود ۴۰ پیکسل. [راهنمای ساخت طرح‌ها](docs/premium-game-art.md)

این شاخه از `feat/saina-family-story` جدا شده است؛ شاخهٔ عمارت و بیلدهای دیگر تغییر نکرده‌اند.
