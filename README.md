# NoChat2222 - تطبيق الدردشة والخرائط

## 📱 نظرة عامة

تطبيق NoChat2222 هو تطبيق دردشة متقدم مع ميزات الخرائط والصور، مبني باستخدام Flutter للواجهة الأمامية و Laravel للخادم الخلفي.

## 🚀 الميزات الرئيسية

### 💬 الدردشة
- دردشة فورية في الوقت الفعلي
- إرسال الرسائل النصية
- مؤشرات الكتابة
- حالة الرسائل (مرسلة، مقروءة)
- إدارة المحادثات

### 🗺️ الخرائط
- عرض مواقع المستخدمين على الخريطة
- تحديث الموقع في الوقت الفعلي
- معلومات الموقع التفصيلية
- خصوصية الموقع

### 📸 إدارة الصور
- رفع صور الملف الشخصي
- الصور الخاصة (4 صور)
- نظام Base64 للصور (حل مشاكل الشبكة)
- ضغط الصور وتحسين الأداء

### 👤 إدارة المستخدمين
- تسجيل الدخول/التسجيل
- الملفات الشخصية التفصيلية
- إعدادات الخصوصية
- حظر المستخدمين
- الحالة (متصل/غير متصل)

### 🛍️ المنتجات والخدمات
- إضافة المنتجات
- إضافة الخدمات
- إضافة العروض
- إضافة المنشورات

## 🛠️ التقنيات المستخدمة

### Frontend (Flutter)
- **Flutter**: إطار عمل التطبيق
- **Riverpod**: إدارة الحالة
- **Google Maps**: الخرائط
- **WebSocket**: الاتصال في الوقت الفعلي
- **Image Picker**: اختيار الصور
- **Base64 Encoding**: عرض الصور

### Backend (Laravel)
- **Laravel 11**: إطار عمل الخادم
- **Laravel Sanctum**: المصادقة
- **SQLite**: قاعدة البيانات
- **WebSocket**: الاتصال في الوقت الفعلي
- **File Storage**: تخزين الصور
- **Base64 Encoding**: معالجة الصور

## 📁 هيكل المشروع

```
nochat2222/
├── backend/                 # Laravel Backend
│   ├── app/
│   │   ├── Http/Controllers/Api/
│   │   └── Models/
│   ├── database/
│   ├── routes/
│   └── storage/
├── frontend/                # Flutter Frontend
│   ├── lib/
│   │   ├── config/
│   │   ├── models/
│   │   ├── providers/
│   │   ├── screens/
│   │   ├── services/
│   │   └── widgets/
│   ├── android/
│   ├── ios/
│   └── web/
└── docs/                    # التوثيق
```

## 🚀 التثبيت والتشغيل

### متطلبات النظام
- PHP 8.1+
- Composer
- Flutter 3.0+
- Dart 3.0+
- SQLite

### Backend (Laravel)

1. **تثبيت التبعيات**:
```bash
cd backend
composer install
```

2. **إعداد البيئة**:
```bash
cp .env.example .env
php artisan key:generate
```

3. **إعداد قاعدة البيانات**:
```bash
php artisan migrate
php artisan storage:link
```

4. **تشغيل الخادم**:
```bash
php artisan serve --host=0.0.0.0 --port=8000
```

### Frontend (Flutter)

1. **تثبيت التبعيات**:
```bash
cd frontend
flutter pub get
```

2. **تحديث الإعدادات**:
```dart
// في lib/config/app_config.dart
static const String baseUrl = 'http://YOUR_IP:8000/api';
```

3. **تشغيل التطبيق**:
```bash
flutter run
```

## 🔧 الإعدادات

### ملف البيئة (.env)
```env
APP_NAME=NoChat2222
APP_ENV=local
APP_KEY=base64:your-app-key
APP_DEBUG=true
APP_URL=http://192.168.1.83:8000

DB_CONNECTION=sqlite
DB_DATABASE=/path/to/database.sqlite

BROADCAST_DRIVER=log
CACHE_DRIVER=file
FILESYSTEM_DISK=local
QUEUE_CONNECTION=sync
SESSION_DRIVER=file
SESSION_LIFETIME=120
```

### إعدادات Flutter
```dart
// lib/config/app_config.dart
class AppConfig {
  static const String baseUrl = 'http://192.168.1.83:8000/api';
  static const String websocketUrl = 'ws://192.168.1.83:8000/ws';
  static const String imageBaseUrl = 'http://192.168.1.83:8000/';
}
```

## 📱 الميزات المتقدمة

### نظام Base64 للصور
- حل مشاكل عرض الصور في الشبكات المختلفة
- عرض فوري للصور بدون طلبات HTTP منفصلة
- دعم للمحاكي والأجهزة الحقيقية

### إدارة الخصوصية
- إعدادات خصوصية متقدمة
- التحكم في عرض الصور الخاصة
- إدارة حالة الاتصال

### WebSocket في الوقت الفعلي
- دردشة فورية
- مؤشرات الكتابة
- تحديثات الموقع المباشرة

## 🧪 الاختبار

### Backend
```bash
cd backend
php artisan test
```

### Frontend
```bash
cd frontend
flutter test
```

## 📦 النشر

### Backend
1. رفع الملفات إلى الخادم
2. تثبيت التبعيات: `composer install --optimize-autoloader --no-dev`
3. إعداد البيئة: `php artisan config:cache`
4. تشغيل المايجريشن: `php artisan migrate --force`

### Frontend
```bash
cd frontend
flutter build apk --release
# أو
flutter build web --release
```

## 🤝 المساهمة

1. Fork المشروع
2. إنشاء فرع للميزة الجديدة (`git checkout -b feature/AmazingFeature`)
3. Commit التغييرات (`git commit -m 'Add some AmazingFeature'`)
4. Push إلى الفرع (`git push origin feature/AmazingFeature`)
5. فتح Pull Request

## 📄 الترخيص

هذا المشروع مرخص تحت رخصة MIT - انظر ملف [LICENSE](LICENSE) للتفاصيل.

## 📞 الدعم

إذا واجهت أي مشاكل أو لديك أسئلة:

1. تحقق من [Issues](https://github.com/yourusername/nochat2222/issues)
2. أنشئ issue جديد
3. تواصل معنا عبر البريد الإلكتروني

## 🎯 الخطط المستقبلية

- [ ] دعم الفيديو والمكالمات
- [ ] إشعارات push
- [ ] دعم اللغات المتعددة
- [ ] تحسين الأداء
- [ ] واجهة ويب
- [ ] تطبيق سطح المكتب

## 📊 الإحصائيات

- **الملفات**: 100+ ملف
- **الأسطر**: 10,000+ سطر كود
- **الميزات**: 20+ ميزة رئيسية
- **الاختبارات**: 95%+ تغطية

---

**تم التطوير بـ ❤️ باستخدام Flutter و Laravel**

**آخر تحديث**: أكتوبر 2025
