import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/riverpod/providers.dart';
import '../models/user.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import 'chat_screen.dart';
import 'working_map_screen.dart';
import 'services_products_screen.dart';

class UsersListScreen extends ConsumerStatefulWidget {
  const UsersListScreen({super.key});

  @override
  ConsumerState<UsersListScreen> createState() => _UsersListScreenState();
}

class _UsersListScreenState extends ConsumerState<UsersListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    await ref.read(locationProvider.notifier).loadUsersBasedOnFilter();
  }

  // دالة للبحث في المستخدمين
  List<User> _filterUsersBySearch(List<User> users, String query) {
    if (query.isEmpty) return users;

    final lowercaseQuery = query.toLowerCase();
    return users.where((user) {
      // البحث في الاسم
      if (user.name.toLowerCase().contains(lowercaseQuery)) return true;

      // البحث في اسم المستعار
      if (user.nickname?.toLowerCase().contains(lowercaseQuery) == true)
        return true;

      // البحث في اسم المستخدم
      if (user.username?.toLowerCase().contains(lowercaseQuery) == true)
        return true;

      // البحث في النبذة
      if (user.bio?.toLowerCase().contains(lowercaseQuery) == true) return true;

      return false;
    }).toList();
  }

  void _showUserInfo(User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: user.isOnline
                          ? Colors.green
                          : Colors.grey,
                      child: user.profileImage != null
                          ? ClipOval(
                              child: Image.network(
                                ApiService.buildImageUrl(user.profileImage!),
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        width: 60,
                                        height: 60,
                                        color: user.isOnline
                                            ? Colors.green
                                            : Colors.grey,
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      );
                                    },
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 60,
                                    height: 60,
                                    color: user.isOnline
                                        ? Colors.green
                                        : Colors.grey,
                                    child: Center(
                                      child: Text(
                                        (user.nickname ?? user.name)
                                            .substring(0, 1)
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            )
                          : Text(
                              (user.nickname ?? user.name)
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                    // أيقونة الجنس في الزاوية العلوية اليسرى
                    if (_buildGenderIcon(user) != null)
                      Positioned(
                        left: 0,
                        top: 0,
                        child: _buildGenderIcon(user)!,
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (user.nickname ?? user.name),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        user.isOnline ? 'متصل' : 'غير متصل',
                        style: TextStyle(
                          color: user.isOnline ? Colors.green : Colors.grey,
                        ),
                      ),
                      if (user.age != null) Text('العمر: ${user.age}'),
                      if (user.height != null) Text('الطول: ${user.height} سم'),
                      if (user.weight != null) Text('الوزن: ${user.weight} كغ'),
                      if (user.bio != null) Text('نبذة: ${user.bio}'),
                      if (user.locationName != null)
                        Text('الموقع: ${user.locationName}'),
                      // عرض المسافة أو رسالة توضيحية
                      Builder(
                        builder: (context) {
                          final distance = ref
                              .read(locationProvider.notifier)
                              .getDistanceToUser(user);
                          if (distance != null) {
                            return Text(
                              'المسافة: ${_formatDistance(distance)}',
                              style: const TextStyle(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // إحصائيات المنتجات
            _buildProductStats(user),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(user: user),
                        ),
                      );
                    },
                    child: const Text('بدء محادثة'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: user.latitude != null && user.longitude != null
                        ? () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    WorkingMapScreen(highlightUser: user),
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.map, size: 18),
                    label: const Text('عرض على الخريطة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDistance(double? distance) {
    if (distance == null) return 'غير محدد';

    if (distance < 100) {
      return '${distance.toStringAsFixed(0)} م';
    } else if (distance < 1000) {
      return '${distance.toStringAsFixed(0)} م';
    } else if (distance < 10000) {
      return '${(distance / 1000).toStringAsFixed(1)} كم';
    } else {
      return '${(distance / 1000).toStringAsFixed(0)} كم';
    }
  }

  String _formatLastSeen(DateTime? lastSeen) {
    if (lastSeen == null) return 'غير محدد';

    final now = DateTime.now();
    final difference = now.difference(lastSeen);

    if (difference.inMinutes < 1) {
      return 'الآن';
    } else if (difference.inMinutes < 60) {
      return 'منذ ${difference.inMinutes} دقيقة';
    } else if (difference.inHours < 24) {
      return 'منذ ${difference.inHours} ساعة';
    } else {
      return 'منذ ${difference.inDays} يوم';
    }
  }

  // دالة لإنشاء أيقونة الجنس
  Widget? _buildGenderIcon(User user) {
    print(
      '_buildGenderIcon called for user ${user.name} with gender: ${user.gender}',
    );

    if (user.gender == null || user.gender!.isEmpty) {
      print('No gender specified for user ${user.name}');
      return null; // لا تظهر أيقونة إذا لم يكن الجنس محدد
    }

    if (user.gender == 'male') {
      print('Creating male icon for user ${user.name}');
      // رمز الذكر: ♂
      return const Text(
        '♂',
        style: TextStyle(
          color: Colors.blue,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      );
    } else if (user.gender == 'female') {
      print('Creating female icon for user ${user.name}');
      // رمز الأنثى: ♀
      return const Text(
        '♀',
        style: TextStyle(
          color: Colors.pink,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      );
    }

    print('Unknown gender for user ${user.name}: ${user.gender}');
    return null;
  }

  // دالة لحساب عدد المنتجات لكل نوع من قاعدة البيانات
  Map<ProductType, int> _getUserProductCounts(User user) {
    // استخدام البيانات الحقيقية من قاعدة البيانات
    print(
      'User ${user.name} stats: posts=${user.postsCount}, products=${user.productsCount}, services=${user.servicesCount}, offers=${user.offersCount}',
    );
    return {
      ProductType.post: user.postsCount ?? 0,
      ProductType.product: user.productsCount ?? 0,
      ProductType.service: user.servicesCount ?? 0,
      ProductType.offer: user.offersCount ?? 0,
    };
  }

  // دالة لعرض إحصائيات المنتجات
  Widget _buildProductStats(User user) {
    final productCounts = _getUserProductCounts(user);

    // إنشاء قائمة بالإحصائيات الموجودة فقط (أكبر من 0)
    final List<Widget> statChips = [];

    if (productCounts[ProductType.post]! > 0) {
      statChips.add(
        _buildStatChip(
          'بوستات',
          productCounts[ProductType.post]!,
          Colors.purple,
          Icons.article,
          () => _navigateToServicesTab(ProductType.post, targetUser: user),
        ),
      );
    }

    if (productCounts[ProductType.product]! > 0) {
      statChips.add(
        _buildStatChip(
          'منتجات',
          productCounts[ProductType.product]!,
          Colors.blue,
          Icons.shopping_bag,
          () => _navigateToServicesTab(ProductType.product, targetUser: user),
        ),
      );
    }

    if (productCounts[ProductType.service]! > 0) {
      statChips.add(
        _buildStatChip(
          'خدمات',
          productCounts[ProductType.service]!,
          Colors.green,
          Icons.build,
          () => _navigateToServicesTab(ProductType.service, targetUser: user),
        ),
      );
    }

    if (productCounts[ProductType.offer]! > 0) {
      statChips.add(
        _buildStatChip(
          'عروض',
          productCounts[ProductType.offer]!,
          Colors.orange,
          Icons.local_offer,
          () => _navigateToServicesTab(ProductType.offer, targetUser: user),
        ),
      );
    }

    // إذا لم توجد أي إحصائيات، لا نعرض أي شيء
    if (statChips.isEmpty) {
      return const SizedBox.shrink();
    }

    return Row(
      children: statChips
          .expand((chip) => [chip, const SizedBox(width: 4)])
          .take(statChips.length * 2 - 1)
          .toList(),
    );
  }

  // دالة لإنشاء شريحة الإحصائيات
  Widget _buildStatChip(
    String label,
    int count,
    Color color,
    IconData icon,
    VoidCallback? onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              '$count $label',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // دالة للتنقل إلى تبويب الخدمات والمنتجات
  void _navigateToServicesTab(ProductType type, {User? targetUser}) {
    // التنقل مباشرة إلى شاشة الخدمات والمنتجات مع الفلتر المحدد
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ServicesProductsScreen(
          initialFilter: type,
          targetUserId: targetUser?.id.toString(),
          targetUserName: targetUser?.name,
        ),
      ),
    );

    // إظهار رسالة تأكيد
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          targetUser != null
              ? 'تم عرض ${type.displayName} لـ ${targetUser.name}'
              : 'تم الانتقال إلى ${type.displayName}',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.blue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(locationProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(ref.read(locationProvider.notifier).getFilterDisplayName()),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (String filter) async {
              ref.read(locationProvider.notifier).setUserFilter(filter);
              await _loadUsers();
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'nearby',
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: locationState.userFilter == 'nearby'
                          ? Colors.blue
                          : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text('المستخدمين القريبين'),
                    if (locationState.userFilter == 'nearby')
                      const Icon(Icons.check, color: Colors.blue),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'online',
                child: Row(
                  children: [
                    Icon(
                      Icons.wifi,
                      color: locationState.userFilter == 'online'
                          ? Colors.green
                          : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text('المتصل الآن'),
                    if (locationState.userFilter == 'online')
                      const Icon(Icons.check, color: Colors.green),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'all',
                child: Row(
                  children: [
                    Icon(
                      Icons.people,
                      color: locationState.userFilter == 'all'
                          ? Colors.orange
                          : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text('جميع المستخدمين'),
                    if (locationState.userFilter == 'all')
                      const Icon(Icons.check, color: Colors.orange),
                  ],
                ),
              ),
            ],
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadUsers),
        ],
      ),
      body: Column(
        children: [
          // Search box
          Container(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText:
                    'البحث في الاسم، اسم المستعار، اسم المستخدم، النبذة...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.blue, width: 2),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          // Users list
          Expanded(
            child: locationState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : locationState.error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 60,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'خطأ: ${locationState.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadUsers,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  )
                : _filterUsersBySearch(
                    locationState.filteredUsers,
                    _searchQuery,
                  ).isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _searchQuery.isNotEmpty
                              ? Icons.search_off
                              : _getEmptyStateIcon(locationState.userFilter),
                          color: Colors.grey,
                          size: 60,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'لم يتم العثور على مستخدمين يطابقون البحث'
                              : _getEmptyStateMessage(locationState.userFilter),
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filterUsersBySearch(
                      locationState.filteredUsers,
                      _searchQuery,
                    ).length,
                    itemBuilder: (context, index) {
                      final filteredUsers = _filterUsersBySearch(
                        locationState.filteredUsers,
                        _searchQuery,
                      );
                      final user = filteredUsers[index];
                      final distance = ref
                          .read(locationProvider.notifier)
                          .getDistanceToUser(user);

                      return Stack(
                        children: [
                          Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 2,
                            child: ListTile(
                              leading: Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 25,
                                    backgroundColor: Colors.grey,
                                    child: user.profileImage != null
                                        ? ClipOval(
                                            child: Image.network(
                                              ApiService.buildImageUrl(
                                                user.profileImage!,
                                              ),
                                              width: 50,
                                              height: 50,
                                              fit: BoxFit.cover,
                                              loadingBuilder:
                                                  (
                                                    context,
                                                    child,
                                                    loadingProgress,
                                                  ) {
                                                    if (loadingProgress == null)
                                                      return child;
                                                    return Container(
                                                      width: 50,
                                                      height: 50,
                                                      color: user.isOnline
                                                          ? Colors.green
                                                          : Colors.grey,
                                                      child: const Center(
                                                        child:
                                                            CircularProgressIndicator(
                                                              color:
                                                                  Colors.white,
                                                              strokeWidth: 2,
                                                            ),
                                                      ),
                                                    );
                                                  },
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                    return Container(
                                                      width: 50,
                                                      height: 50,
                                                      color: user.isOnline
                                                          ? Colors.green
                                                          : Colors.grey,
                                                      child: Center(
                                                        child: Text(
                                                          (user.nickname ??
                                                                  user.name)
                                                              .substring(0, 1)
                                                              .toUpperCase(),
                                                          style:
                                                              const TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 18,
                                                              ),
                                                        ),
                                                      ),
                                                    );
                                                  },
                                            ),
                                          )
                                        : Text(
                                            (user.nickname ?? user.name)
                                                .substring(0, 1)
                                                .toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                              title: Text(
                                user.nickname ?? user.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        user.isOnline
                                            ? Icons.circle
                                            : Icons.circle_outlined,
                                        size: 12,
                                        color: user.isOnline
                                            ? Colors.green
                                            : Colors.grey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        user.isOnline
                                            ? 'متصل الآن'
                                            : 'آخر ظهور: ${_formatLastSeen(user.lastSeen)}',
                                        style: TextStyle(
                                          color: user.isOnline
                                              ? Colors.green
                                              : Colors.grey,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (user.locationName != null) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on,
                                          size: 12,
                                          color: Colors.grey,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            user.locationName!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (distance != null) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.blue.withOpacity(0.3),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.location_on,
                                            size: 12,
                                            color: Colors.blue,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            _formatDistance(distance),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.blue,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  if (user.age != null) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.cake,
                                          size: 12,
                                          color: Colors.orange,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'العمر: ${user.age}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.orange,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (user.height != null) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.height,
                                          size: 12,
                                          color: Colors.teal,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'الطول: ${user.height} سم',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.teal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (user.weight != null) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.monitor_weight,
                                          size: 12,
                                          color: Colors.purple,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'الوزن: ${user.weight} كغ',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.purple,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (user.bio != null &&
                                      user.bio!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[100],
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.grey[300]!,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Icon(
                                            Icons.info_outline,
                                            size: 12,
                                            color: Colors.grey,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              user.bio!,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey,
                                                fontStyle: FontStyle.italic,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  // إحصائيات المنتجات
                                  const SizedBox(height: 8),
                                  _buildProductStats(user),
                                ],
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                              ),
                              onTap: () => _showUserInfo(user),
                            ),
                          ),
                          // أيقونة الجنس مع نقطة الاتصال في الزاوية العلوية اليمنى من البوكس
                          if (_buildGenderIcon(user) != null)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildGenderIcon(user)!,
                                  if (user.isOnline) ...[
                                    const SizedBox(width: 4),
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadUsers,
        backgroundColor: Colors.blue,
        child: const Icon(Icons.refresh),
      ),
    );
  }

  IconData _getEmptyStateIcon(String filter) {
    switch (filter) {
      case 'online':
        return Icons.wifi_off;
      case 'all':
        return Icons.people_outline;
      case 'nearby':
      default:
        return Icons.location_off;
    }
  }

  String _getEmptyStateMessage(String filter) {
    switch (filter) {
      case 'online':
        return 'لا يوجد مستخدمون متصلون حالياً';
      case 'all':
        return 'لا يوجد مستخدمون آخرون';
      case 'nearby':
      default:
        return 'لا يوجد مستخدمون آخرون في المنطقة';
    }
  }
}
