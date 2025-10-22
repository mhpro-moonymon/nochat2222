# دليل إعداد المشروع على جهاز جديد

## 🚀 إعداد سريع على لابتوب جديد

### 📋 المتطلبات الأساسية

#### **1. تثبيت الأدوات المطلوبة**:

##### **PHP & Composer**:
```bash
# macOS (باستخدام Homebrew)
brew install php@8.1
brew install composer

# Ubuntu/Debian
sudo apt update
sudo apt install php8.1 php8.1-cli php8.1-mbstring php8.1-xml php8.1-sqlite3
curl -sS https://getcomposer.org/installer | php
sudo mv composer.phar /usr/local/bin/composer

# Windows
# حمل PHP من: https://windows.php.net/download/
# حمل Composer من: https://getcomposer.org/download/
```

##### **Flutter**:
```bash
# macOS
brew install --cask flutter

# Ubuntu/Debian
sudo snap install flutter --classic

# Windows
# حمل Flutter من: https://flutter.dev/docs/get-started/install/windows
```

##### **Git**:
```bash
# macOS
brew install git

# Ubuntu/Debian
sudo apt install git

# Windows
# حمل Git من: https://git-scm.com/download/win
```

### 🔄 **استنساخ المشروع**:

```bash
# استنساخ المشروع
git clone https://github.com/mhpro-moonymon/nochat2222.git
cd nochat2222
```

### 🛠️ **إعداد Backend (Laravel)**:

#### **1. تثبيت التبعيات**:
```bash
cd backend
composer install
```

#### **2. إعداد البيئة**:
```bash
# نسخ ملف البيئة
cp .env.example .env

# تعديل ملف .env (اختياري)
nano .env
```

#### **3. إعداد قاعدة البيانات**:
```bash
# إنشاء قاعدة البيانات
touch database/database.sqlite

# تشغيل المايجريشن
php artisan migrate

# ربط التخزين
php artisan storage:link
```

#### **4. توليد المفاتيح**:
```bash
# توليد مفتاح التطبيق
php artisan key:generate

# تحديث الـ config cache
php artisan config:cache
```

### 📱 **إعداد Frontend (Flutter)**:

#### **1. تثبيت التبعيات**:
```bash
cd ../frontend
flutter pub get
```

#### **2. تحديث الإعدادات** (اختياري):
```dart
// في lib/config/app_config.dart
class AppConfig {
  // غيّر IP حسب الشبكة الجديدة
  static const String baseUrl = 'http://YOUR_NEW_IP:8000/api';
  static const String websocketUrl = 'ws://YOUR_NEW_IP:8000/ws';
  static const String imageBaseUrl = 'http://YOUR_NEW_IP:8000/';
}
```

#### **3. التحقق من Flutter**:
```bash
flutter doctor
```

### 🚀 **تشغيل المشروع**:

#### **1. تشغيل Backend**:
```bash
cd backend
php artisan serve --host=0.0.0.0 --port=8000
```

#### **2. تشغيل Frontend** (في terminal جديد):
```bash
cd frontend
flutter run
```

## 🔧 **إعدادات الشبكة**

### **العثور على IP الجديد**:

#### **macOS/Linux**:
```bash
ifconfig | grep "inet " | grep -v 127.0.0.1
```

#### **Windows**:
```cmd
ipconfig | findstr "IPv4"
```

### **تحديث الإعدادات**:

#### **1. Backend (.env)**:
```env
APP_URL=http://YOUR_NEW_IP:8000
```

#### **2. Frontend (app_config.dart)**:
```dart
static const String baseUrl = 'http://YOUR_NEW_IP:8000/api';
```

## 🐛 **حل المشاكل الشائعة**

### **مشكلة: Composer install فشل**
```bash
# تحديث Composer
composer self-update

# مسح cache
composer clear-cache

# إعادة المحاولة
composer install --no-cache
```

### **مشكلة: Flutter pub get فشل**
```bash
# تنظيف cache
flutter clean
flutter pub cache clean

# إعادة المحاولة
flutter pub get
```

### **مشكلة: قاعدة البيانات**
```bash
# حذف قاعدة البيانات القديمة
rm database/database.sqlite

# إنشاء جديدة
touch database/database.sqlite

# إعادة المايجريشن
php artisan migrate:fresh
```

### **مشكلة: الصور لا تظهر**
```bash
# إعادة ربط التخزين
php artisan storage:link

# تحديث الصلاحيات
chmod -R 755 storage/
chmod -R 755 public/storage/
```

## 📱 **اختبار التطبيق**

### **1. اختبار Backend**:
```bash
# في المتصفح
http://YOUR_IP:8000

# اختبار API
curl http://YOUR_IP:8000/api/test
```

### **2. اختبار Frontend**:
```bash
# تشغيل على المحاكي
flutter run

# تشغيل على الجهاز
flutter run -d device
```

## 🔄 **التحديثات المستقبلية**

### **سحب التحديثات**:
```bash
# سحب آخر التحديثات
git pull origin main

# تحديث Backend
cd backend
composer install
php artisan migrate

# تحديث Frontend
cd ../frontend
flutter pub get
```

### **إرسال التحديثات**:
```bash
# إضافة التغييرات
git add .

# عمل commit
git commit -m "وصف التغييرات"

# رفع التغييرات
git push origin main
```

## 🌐 **إعدادات مختلفة للشبكات**

### **الشبكة المحلية**:
```env
# .env
APP_URL=http://192.168.1.XXX:8000
```

### **المحاكي**:
```env
# .env
APP_URL=http://10.0.2.2:8000
```

### **Localhost**:
```env
# .env
APP_URL=http://127.0.0.1:8000
```

## 📋 **قائمة التحقق**

- [ ] تثبيت PHP 8.1+
- [ ] تثبيت Composer
- [ ] تثبيت Flutter
- [ ] تثبيت Git
- [ ] استنساخ المشروع
- [ ] `composer install`
- [ ] `flutter pub get`
- [ ] نسخ `.env.example` إلى `.env`
- [ ] `php artisan key:generate`
- [ ] `php artisan migrate`
- [ ] `php artisan storage:link`
- [ ] تحديث IP في الإعدادات
- [ ] تشغيل Backend
- [ ] تشغيل Frontend
- [ ] اختبار التطبيق

## 🆘 **الدعم**

إذا واجهت أي مشاكل:

1. **تحقق من المتطلبات**: `php -v`, `composer -V`, `flutter doctor`
2. **تحقق من الشبكة**: ping IP الجديد
3. **تحقق من المنافذ**: netstat -an | grep 8000
4. **تحقق من الصلاحيات**: ls -la storage/
5. **تحقق من الـ logs**: tail -f storage/logs/laravel.log

---

## 🎉 **تهانينا!**

بعد اتباع هذا الدليل، سيكون لديك:
- ✅ مشروع يعمل على الجهاز الجديد
- ✅ جميع الميزات تعمل بشكل صحيح
- ✅ إمكانية التطوير والتحديث
- ✅ نسخ احتياطية آمنة

**استمتع بالتطوير!** 🚀
