# تعليمات نشر الباك إند على الخادم

## 1. رفع الملفات
- ارفع جميع ملفات مجلد `backend` إلى الخادم
- تأكد من أن الملفات في المجلد الصحيح

## 2. إعداد قاعدة البيانات
```bash
# إنشاء قاعدة البيانات
CREATE DATABASE nochat_db;

# إنشاء مستخدم قاعدة البيانات
CREATE USER 'nochat_user'@'localhost' IDENTIFIED BY 'your_password';
GRANT ALL PRIVILEGES ON nochat_db.* TO 'nochat_user'@'localhost';
FLUSH PRIVILEGES;
```

## 3. إعداد ملف .env
```env
APP_NAME=Laravel
APP_ENV=production
APP_KEY=base64:your-app-key-here
APP_DEBUG=false
APP_TIMEZONE=UTC
APP_URL=http://web-app.linkpc.net

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=nochat_db
DB_USERNAME=nochat_user
DB_PASSWORD=your_password

SANCTUM_STATEFUL_DOMAINS=web-app.linkpc.net,localhost:3000,localhost:8000
CORS_ALLOWED_ORIGINS=http://web-app.linkpc.net,http://localhost:3000,http://localhost:8000
```

## 4. تشغيل الأوامر
```bash
# تثبيت الحزم
composer install --optimize-autoloader --no-dev

# إنشاء مفتاح التطبيق
php artisan key:generate

# تشغيل المايجريشن
php artisan migrate

# إنشاء رابط التخزين
php artisan storage:link

# مسح الكاش
php artisan config:cache
php artisan route:cache
php artisan view:cache
```

## 5. إعداد الخادم
- تأكد من أن PHP 8.1+ مثبت
- تأكد من أن MySQL مثبت
- تأكد من أن Composer مثبت
- تأكد من أن Laravel Sanctum يعمل

## 6. اختبار API
```bash
# اختبار المسار الرئيسي
curl http://web-app.linkpc.net/api

# اختبار إنشاء مستخدم مجهول
curl -X POST http://web-app.linkpc.net/api/anonymous-login
```

## 7. إعدادات الأمان
- تأكد من أن ملف `.env` محمي
- تأكد من أن مجلد `storage` قابل للكتابة
- تأكد من أن مجلد `bootstrap/cache` قابل للكتابة
