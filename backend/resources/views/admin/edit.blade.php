<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>تعديل المستخدم</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
</head>
<body>
    <div class="container mt-5">
        <h1 class="mb-4">تعديل المستخدم: {{ $user->name }}</h1>
        
        @if ($errors->any())
            <div class="alert alert-danger">
                <ul class="mb-0">
                    @foreach ($errors->all() as $error)
                        <li>{{ $error }}</li>
                    @endforeach
                </ul>
            </div>
        @endif
        
        @if (session('success'))
            <div class="alert alert-success">
                {{ session('success') }}
            </div>
        @endif
        
        <form action="/admin/users/{{ $user->id }}/update" method="POST">
            
            <div class="mb-3">
                <label for="name" class="form-label">الاسم</label>
                <input type="text" class="form-control" id="name" name="name" value="{{ old('name', $user->name) }}" required>
            </div>
            
            <div class="mb-3">
                <label for="email" class="form-label">البريد الإلكتروني</label>
                <input type="email" class="form-control" id="email" name="email" value="{{ old('email', $user->email) }}" required>
            </div>
            
            <div class="mb-3">
                <label for="nickname" class="form-label">الاسم المستعار</label>
                <input type="text" class="form-control" id="nickname" name="nickname" value="{{ old('nickname', $user->nickname) }}">
            </div>
            
            <div class="mb-3">
                <label for="age" class="form-label">العمر</label>
                <input type="number" class="form-control" id="age" name="age" value="{{ old('age', $user->age) }}">
            </div>
            
            <div class="mb-3">
                <label for="height" class="form-label">الطول (سم)</label>
                <input type="number" class="form-control" id="height" name="height" value="{{ old('height', $user->height) }}">
            </div>
            
            <div class="mb-3">
                <label for="weight" class="form-label">الوزن (كجم)</label>
                <input type="number" class="form-control" id="weight" name="weight" value="{{ old('weight', $user->weight) }}">
            </div>
            
            <div class="mb-3">
                <label for="bio" class="form-label">نبذة شخصية</label>
                <textarea class="form-control" id="bio" name="bio" rows="3">{{ old('bio', $user->bio) }}</textarea>
            </div>
            
            <div class="mb-3">
                <label for="phone" class="form-label">رقم الهاتف</label>
                <input type="text" class="form-control" id="phone" name="phone" value="{{ old('phone', $user->phone) }}">
            </div>
            
            <button type="submit" class="btn btn-primary">حفظ التغييرات</button>
            <a href="/admin" class="btn btn-secondary">العودة</a>
        </form>
    </div>
</body>
</html>
