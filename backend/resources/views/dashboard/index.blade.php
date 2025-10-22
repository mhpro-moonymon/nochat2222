@extends('dashboard.layout')

@section('title', 'لوحة التحكم - إدارة المستخدمين')
@section('page-title', 'إدارة المستخدمين')

@section('content')
<!-- Statistics Cards -->
<div class="row mb-4">
    <div class="col-md-3 mb-3">
        <div class="card stat-card">
            <div class="card-body text-center">
                <i class="fas fa-users fa-2x mb-3"></i>
                <div class="stat-number">{{ $stats['total_users'] }}</div>
                <div>إجمالي المستخدمين</div>
            </div>
        </div>
    </div>
    <div class="col-md-3 mb-3">
        <div class="card stat-card">
            <div class="card-body text-center">
                <i class="fas fa-wifi fa-2x mb-3"></i>
                <div class="stat-number">{{ $stats['online_users'] }}</div>
                <div>المستخدمين المتصلين</div>
            </div>
        </div>
    </div>
    <div class="col-md-3 mb-3">
        <div class="card stat-card">
            <div class="card-body text-center">
                <i class="fas fa-map-marker-alt fa-2x mb-3"></i>
                <div class="stat-number">{{ $stats['users_with_location'] }}</div>
                <div>المستخدمين مع موقع</div>
            </div>
        </div>
    </div>
    <div class="col-md-3 mb-3">
        <div class="card stat-card">
            <div class="card-body text-center">
                <i class="fas fa-user-plus fa-2x mb-3"></i>
                <div class="stat-number">{{ $stats['recent_users'] }}</div>
                <div>مستخدمين جدد (أسبوع)</div>
            </div>
        </div>
    </div>
</div>

<!-- Users Table -->
<div class="card">
    <div class="card-header d-flex justify-content-between align-items-center">
        <h5 class="mb-0">
            <i class="fas fa-users"></i>
            قائمة المستخدمين
        </h5>
        <div>
            <span class="badge bg-primary">{{ $users->total() }} مستخدم</span>
        </div>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover mb-0">
                <thead>
                    <tr>
                        <th>المستخدم</th>
                        <th>البريد الإلكتروني</th>
                        <th>الحالة</th>
                        <th>الموقع</th>
                        <th>آخر ظهور</th>
                        <th>تاريخ التسجيل</th>
                        <th>الإجراءات</th>
                    </tr>
                </thead>
                <tbody>
                    @forelse($users as $user)
                        <tr>
                            <td>
                                <div class="d-flex align-items-center">
                                    <div class="avatar-circle me-3">
                                        <i class="fas fa-user"></i>
                                    </div>
                                    <div>
                                        <div class="fw-bold">{{ $user->name }}</div>
                                        @if($user->nickname)
                                            <small class="text-muted">{{ $user->nickname }}</small>
                                        @endif
                                    </div>
                                </div>
                            </td>
                            <td>
                                <span class="text-muted">{{ $user->email }}</span>
                            </td>
                            <td>
                                @if($user->is_online)
                                    <span class="badge bg-success">
                                        <i class="fas fa-circle status-online"></i>
                                        متصل
                                    </span>
                                @else
                                    <span class="badge bg-secondary">
                                        <i class="fas fa-circle status-offline"></i>
                                        غير متصل
                                    </span>
                                @endif
                            </td>
                            <td>
                                @if($user->latitude && $user->longitude)
                                    <span class="badge bg-info">
                                        <i class="fas fa-map-marker-alt"></i>
                                        {{ $user->location_name ?? 'موقع محدد' }}
                                    </span>
                                @else
                                    <span class="text-muted">لا يوجد موقع</span>
                                @endif
                            </td>
                            <td>
                                @if($user->last_seen)
                                    <small class="text-muted">
                                        {{ $user->last_seen->diffForHumans() }}
                                    </small>
                                @else
                                    <span class="text-muted">لم يظهر بعد</span>
                                @endif
                            </td>
                            <td>
                                <small class="text-muted">
                                    {{ $user->created_at->format('Y-m-d') }}
                                </small>
                            </td>
                            <td>
                                <div class="btn-group" role="group">
                                    <a href="{{ route('dashboard.edit', $user) }}" 
                                       class="btn btn-sm btn-outline-primary btn-action" 
                                       title="تعديل">
                                        <i class="fas fa-edit"></i>
                                    </a>
                                    
                                    <form action="{{ route('dashboard.toggle-online', $user) }}" 
                                          method="POST" class="d-inline">
                                        <button type="submit" 
                                                class="btn btn-sm btn-outline-{{ $user->is_online ? 'warning' : 'success' }} btn-action"
                                                title="{{ $user->is_online ? 'إيقاف الاتصال' : 'تفعيل الاتصال' }}">
                                            <i class="fas fa-{{ $user->is_online ? 'pause' : 'play' }}"></i>
                                        </button>
                                    </form>
                                    
                                    @if($user->latitude && $user->longitude)
                                        <form action="{{ route('dashboard.clear-location', $user) }}" 
                                              method="POST" class="d-inline">
                                            <button type="submit" 
                                                    class="btn btn-sm btn-outline-warning btn-action"
                                                    title="مسح الموقع"
                                                    onclick="return confirm('هل تريد مسح موقع هذا المستخدم؟')">
                                                <i class="fas fa-map-marker-alt"></i>
                                            </button>
                                        </form>
                                    @endif
                                    
                                    <form action="{{ route('dashboard.destroy', $user) }}" 
                                          method="POST" class="d-inline">
                                        @method('DELETE')
                                        <button type="submit" 
                                                class="btn btn-sm btn-outline-danger btn-action"
                                                title="حذف"
                                                onclick="return confirm('هل أنت متأكد من حذف هذا المستخدم؟ لا يمكن التراجع عن هذا الإجراء.')">
                                            <i class="fas fa-trash"></i>
                                        </button>
                                    </form>
                                </div>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="7" class="text-center py-4">
                                <i class="fas fa-users fa-3x text-muted mb-3"></i>
                                <div class="text-muted">لا يوجد مستخدمين</div>
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>
    
    @if($users->hasPages())
        <div class="card-footer">
            <div class="d-flex justify-content-center">
                {{ $users->links() }}
            </div>
        </div>
    @endif
</div>

<style>
.avatar-circle {
    width: 40px;
    height: 40px;
    border-radius: 50%;
    background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    display: flex;
    align-items: center;
    justify-content: center;
    color: white;
    font-size: 16px;
}

.btn-action {
    transition: all 0.3s ease;
}

.btn-action:hover {
    transform: scale(1.1);
}

.pagination {
    margin-bottom: 0;
}

.pagination .page-link {
    border-radius: 8px;
    margin: 0 2px;
    border: none;
    color: #667eea;
}

.pagination .page-item.active .page-link {
    background-color: #667eea;
    border-color: #667eea;
}

.pagination .page-link:hover {
    background-color: #f8f9fa;
    color: #667eea;
}
</style>
@endsection
