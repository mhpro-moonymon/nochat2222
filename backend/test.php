<?php
// اختبار بسيط للتأكد من أن PHP يعمل
echo "PHP يعمل بشكل صحيح!<br>";
echo "PHP Version: " . phpversion() . "<br>";
echo "Current Time: " . date('Y-m-d H:i:s') . "<br>";

// اختبار الاتصال بقاعدة البيانات
try {
    $pdo = new PDO('mysql:host=127.0.0.1;dbname=nochat_db', 'nochat_user', 'your_password');
    echo "✅ قاعدة البيانات متصلة بنجاح!<br>";
} catch (PDOException $e) {
    echo "❌ خطأ في قاعدة البيانات: " . $e->getMessage() . "<br>";
}

// اختبار Composer
if (file_exists('vendor/autoload.php')) {
    echo "✅ Composer مثبت بنجاح!<br>";
} else {
    echo "❌ Composer غير مثبت!<br>";
}

// اختبار Laravel
if (file_exists('bootstrap/app.php')) {
    echo "✅ Laravel موجود!<br>";
} else {
    echo "❌ Laravel غير موجود!<br>";
}

// اختبار ملف .env
if (file_exists('.env')) {
    echo "✅ ملف .env موجود!<br>";
} else {
    echo "❌ ملف .env غير موجود!<br>";
}
?>
