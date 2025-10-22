# إعداد سريع للخادم

## 1. رفع الملفات
- ارفع جميع ملفات مجلد `backend` إلى الخادم
- تأكد من أن الملفات في المجلد الصحيح

## 2. اختبار PHP
اذهب إلى: `http://web-app.linkpc.net/test.php`

## 3. إعداد قاعدة البيانات
```sql
CREATE DATABASE nochat_db;
CREATE USER 'nochat_user'@'localhost' IDENTIFIED BY 'your_password';
GRANT ALL PRIVILEGES ON nochat_db.* TO 'nochat_user'@'localhost';
FLUSH PRIVILEGES;
```

## 4. إنشاء ملف .env
```env
APP_NAME=Laravel
APP_ENV=production
APP_KEY=base64:ZYbvnCXawKuF85fV49C2HYrBCNuKWGb4t4Kthrl4ntI=
APP_DEBUG=true
APP_URL=http://web-app.linkpc.net

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=nochat_db
DB_USERNAME=nochat_user
DB_PASSWORD=your_password

SANCTUM_STATEFUL_DOMAINS=web-app.linkpc.net
CORS_ALLOWED_ORIGINS=http://web-app.linkpc.net
```

## 5. تشغيل الأوامر (إذا كان لديك SSH)
```bash
composer install --no-dev --optimize-autoloader
php artisan key:generate
php artisan migrate
php artisan config:cache
php artisan route:cache
```

## 6. إعداد الصلاحيات
```bash
chmod -R 755 storage
chmod -R 755 bootstrap/cache
```

## 7. اختبار API
```bash
curl http://web-app.linkpc.net/api/anonymous-login
```

## 8. إذا لم يعمل
- تأكد من أن PHP 8.1+ مثبت
- تأكد من أن MySQL يعمل
- تأكد من أن Composer مثبت
- تحقق من logs الخادم
