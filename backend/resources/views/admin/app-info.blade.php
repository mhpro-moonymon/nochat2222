<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>معلومات التطبيق</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
</head>
<body>
    <div class="container mt-5">
        <div class="row justify-content-center">
            <div class="col-md-8">
                <div class="card">
                    <div class="card-header bg-primary text-white">
                        <h3 class="mb-0">📱 معلومات تطبيق NoChat</h3>
                    </div>
                    <div class="card-body">
                        <div class="row mb-4">
                            <div class="col-md-6">
                                <h5>معلومات التطبيق:</h5>
                                <ul class="list-unstyled">
                                    <li><strong>اسم التطبيق:</strong> NoChat</li>
                                    <li><strong>الإصدار:</strong> 1.0.0 (Release)</li>
                                    <li><strong>النظام:</strong> Android</li>
                                    <li><strong>حجم الملف:</strong> 49 MB</li>
                                    <li><strong>نوع البناء:</strong> Release (محسن للإنتاج)</li>
                                    <li><strong>الخادم:</strong> web-app.linkpc.net</li>
                                    <li><strong>تاريخ البناء:</strong> {{ date('Y-m-d H:i:s') }}</li>
                                </ul>
                            </div>
                            <div class="col-md-6">
                                <h5>الميزات:</h5>
                                <ul>
                                    <li>💬 دردشة فورية</li>
                                    <li>📍 تحديد الموقع</li>
                                    <li>👥 قائمة المستخدمين</li>
                                    <li>🔒 إعدادات الخصوصية</li>
                                    <li>🗺️ خريطة المستخدمين</li>
                                </ul>
                            </div>
                        </div>
                        
                        <div class="text-center">
                            <div class="btn-group mb-3" role="group">
                                <a href="/apps/nochat-app.apk" class="btn btn-success btn-lg" download>
                                    📱 تحميل مباشر
                                </a>
                                <a href="/download-app" class="btn btn-outline-success btn-lg">
                                    ⬇️ تحميل عبر الخادم
                                </a>
                            </div>
                            
                            <div class="alert alert-success">
                                <h6>✨ إصدار محسن:</h6>
                                <p class="mb-2">هذا الإصدار محسن للإنتاج مع:</p>
                                <ul class="mb-0">
                                    <li>حجم أصغر (49 MB بدلاً من 94 MB)</li>
                                    <li>أداء أفضل وسرعة أكبر</li>
                                    <li>استهلاك ذاكرة أقل</li>
                                    <li>استقرار أعلى</li>
                                </ul>
                            </div>
                            
                            <div class="alert alert-primary">
                                <h6>🌐 الخادم الخارجي:</h6>
                                <p class="mb-2">التطبيق متصل بالخادم الخارجي:</p>
                                <ul class="mb-0">
                                    <li><strong>الخادم:</strong> web-app.linkpc.net</li>
                                    <li><strong>API:</strong> http://web-app.linkpc.net/api</li>
                                    <li><strong>المزايا:</strong> متاح من أي مكان في العالم</li>
                                    <li><strong>الاستقرار:</strong> خادم احترافي 24/7</li>
                                </ul>
                            </div>
                            
                            <div class="alert alert-info">
                                <h6>تعليمات التثبيت:</h6>
                                <ol class="text-start">
                                    <li>قم بتحميل ملف APK</li>
                                    <li>افتح إعدادات الأمان في هاتفك</li>
                                    <li>فعّل "مصادر غير معروفة" أو "تثبيت تطبيقات غير معروفة"</li>
                                    <li>اضغط على ملف APK الموجود في مجلد التحميلات</li>
                                    <li>اتبع التعليمات لإكمال التثبيت</li>
                                </ol>
                            </div>
                            
                            <a href="/admin" class="btn btn-secondary">العودة إلى لوحة التحكم</a>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</body>
</html>
