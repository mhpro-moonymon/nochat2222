<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>إدارة المستخدمين</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
</head>
<body>
    <div class="container mt-5">
        <div class="d-flex justify-content-between align-items-center mb-4">
            <h1>إدارة المستخدمين</h1>
            <div class="text-end">
                <div class="btn-group" role="group">
                    <a href="/apps/nochat-app.apk" class="btn btn-success btn-lg" download>
                        📱 تحميل مباشر
                    </a>
                    <a href="/download-app" class="btn btn-outline-success btn-lg">
                        ⬇️ تحميل عبر الخادم
                    </a>
                </div>
                <div class="small text-muted mt-1">
                    حجم الملف: 49 MB | إصدار Android (Release)
                    <br>
                    🌐 متصل بالخادم الخارجي: web-app.linkpc.net
                    <br>
                    <a href="/app-info" class="text-decoration-none">📋 معلومات التطبيق</a>
                </div>
            </div>
        </div>
        
        @if(session('success'))
            <div class="alert alert-success">{{ session('success') }}</div>
        @endif

        <div class="table-responsive">
            <table class="table table-striped">
                <thead>
                    <tr>
                        <th>الاسم</th>
                        <th>البريد الإلكتروني</th>
                        <th>الحالة</th>
                        <th>الإجراءات</th>
                    </tr>
                </thead>
                <tbody>
                    @foreach($users as $user)
                        <tr>
                            <td>{{ $user->name }}</td>
                            <td>{{ $user->email }}</td>
                            <td>
                                @if($user->is_online)
                                    <span class="badge bg-success">متصل</span>
                                @else
                                    <span class="badge bg-secondary">غير متصل</span>
                                @endif
                            </td>
                            <td>
                                <a href="/admin/users/{{ $user->id }}/edit" class="btn btn-sm btn-primary">تعديل</a>
                                <a href="/admin/users/{{ $user->id }}/delete" class="btn btn-sm btn-danger" onclick="return confirm('هل أنت متأكد؟')">حذف</a>
                            </td>
                        </tr>
                    @endforeach
                </tbody>
            </table>
        </div>
    </div>
</body>
</html>
