import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../models/message.dart';
import '../config/app_config.dart';

class ApiService {
  static String get baseUrl {
    // Use configuration from app_config.dart
    String url = AppConfig.baseUrl;
    print('ApiService: Using server: $url');
    return url;
  }

  // Helper method to build full image URL
  static String buildImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return '';
    }

    // If the path already contains the full URL, return as is
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }

    // If the path starts with /storage, use the image base URL
    if (imagePath.startsWith('/storage')) {
      return '${AppConfig.imageBaseUrl}$imagePath';
    }

    // If the path starts with storage (without /), add the slash
    if (imagePath.startsWith('storage')) {
      return '${AppConfig.imageBaseUrl}/$imagePath';
    }

    // For relative paths, assume they are in storage/app/public
    return '${AppConfig.imageBaseUrl}/storage/$imagePath';
  }

  // Health check method
  static Future<bool> isServerHealthy() async {
    try {
      final response = await http
          .get(Uri.parse('${AppConfig.baseUrl}/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      print('ApiService: Health check failed: $e');
      return false;
    }
  }

  String? _token;
  User? _currentUser;

  // Singleton pattern
  static final ApiService instance = ApiService._internal();
  ApiService._internal();

  void setToken(String token) {
    _token = token.isEmpty ? null : token;
    print('ApiService: Token set: $_token');
  }

  void setCurrentUser(User user) {
    _currentUser = user;
  }

  String? get token => _token;
  User? get currentUser => _currentUser;

  Map<String, String> get _headers {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
      print('ApiService: Headers with token: $headers');
    } else {
      print('ApiService: Headers without token: $headers');
    }

    return headers;
  }

  // Auth endpoints
  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/register'),
            headers: _headers,
            body: jsonEncode({
              'name': name,
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && data['success']) {
        return data;
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Registration failed',
        };
      }
    } catch (e) {
      print('Registration error: $e');
      return {
        'success': false,
        'message': 'فشل في الاتصال بالخادم. تأكد من اتصال الإنترنت.',
      };
    }
  }

  /**
   * Anonymous login (create anonymous user)
   */
  Future<Map<String, dynamic>> anonymousLogin() async {
    try {
      final response = await http
          .post(Uri.parse('$baseUrl/anonymous-login'), headers: _headers)
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && data['success']) {
        return data;
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Anonymous login failed',
        };
      }
    } catch (e) {
      print('Anonymous login error: $e');
      return {
        'success': false,
        'message': 'فشل في الاتصال بالخادم. تأكد من اتصال الإنترنت.',
      };
    }
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      print('ApiService: Starting login request to: $baseUrl/login');
      print('ApiService: Login data: email=$email, password=***');

      final response = await http
          .post(
            Uri.parse('$baseUrl/login'),
            headers: _headers,
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      print('ApiService: Login response status: ${response.statusCode}');
      print('ApiService: Login response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success']) {
        print('ApiService: Login successful');
        return data;
      } else {
        print('ApiService: Login failed: ${data['message']}');
        return {'success': false, 'message': data['message'] ?? 'Login failed'};
      }
    } catch (e) {
      print('ApiService: Login error: $e');
      return {
        'success': false,
        'message': 'فشل في الاتصال بالخادم. تأكد من اتصال الإنترنت.',
      };
    }
  }

  Future<void> logout() async {
    try {
      final response = await http
          .post(Uri.parse('$baseUrl/logout'), headers: _headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        _token = null;
        _currentUser = null;
        print('Token and user cleared after successful logout');
      }
    } catch (e) {
      print('Logout error: $e');
      // Clear token and user even if logout request fails
      _token = null;
      _currentUser = null;
      print('Token and user cleared after logout error');
    }
  }

  Future<User> getCurrentUser() async {
    print('ApiService: Getting current user with token: $_token');
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/me'), headers: _headers)
          .timeout(const Duration(seconds: 10));

      print(
        'ApiService: Get current user response status: ${response.statusCode}',
      );
      print('ApiService: Get current user response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success']) {
        final user = User.fromJson(data['data']);
        _currentUser = user; // Store current user
        print('ApiService: Current user retrieved successfully: ${user.id}');
        return user;
      } else {
        print('ApiService: Error getting current user: ${data['message']}');
        throw Exception(data['message'] ?? 'Failed to get user');
      }
    } catch (e) {
      print('ApiService: Get current user error: $e');
      throw Exception('فشل في الحصول على بيانات المستخدم');
    }
  }

  Future<User> convertToRegularAccount(
    String name,
    String email,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/convert-to-regular'),
      headers: _headers,
      body: jsonEncode({'name': name, 'email': email, 'password': password}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      return User.fromJson(data['data']);
    } else {
      throw Exception(data['message'] ?? 'Failed to convert account');
    }
  }

  // User endpoints
  Future<List<User>> getAllUsers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/users'),
      headers: _headers,
    );

    print('ApiService: Get all users response: ${response.statusCode}');
    print('ApiService: Get all users body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      final users = (data['data'] as List)
          .map((user) => User.fromJson(user))
          .toList();
      print('ApiService: Parsed ${users.length} users');
      for (var user in users) {
        print(
          'User ${user.name}: posts=${user.postsCount}, products=${user.productsCount}, services=${user.servicesCount}, offers=${user.offersCount}',
        );
      }
      return users;
    } else {
      throw Exception(data['message'] ?? 'Failed to get users');
    }
  }

  Future<User> getUser(int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/$id'),
      headers: _headers,
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      return User.fromJson(data['data']);
    } else {
      throw Exception(data['message'] ?? 'Failed to get user');
    }
  }

  Future<User> updateProfile(Map<String, dynamic> profileData) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: _headers,
      body: jsonEncode(profileData),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      return User.fromJson(data['data']);
    } else {
      throw Exception(data['message'] ?? 'Failed to update profile');
    }
  }

  // Location endpoints
  Future<User> updateLocation(
    double latitude,
    double longitude,
    String? locationName,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/location'),
      headers: _headers,
      body: jsonEncode({
        'latitude': latitude,
        'longitude': longitude,
        'location_name': locationName,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      return User.fromJson(data['data']);
    } else {
      throw Exception(data['message'] ?? 'Failed to update location');
    }
  }

  Future<List<User>> getUsersLocations() async {
    final response = await http.get(
      Uri.parse('$baseUrl/users-locations'),
      headers: _headers,
    );

    print('ApiService: Get users locations response: ${response.statusCode}');
    print('ApiService: Get users locations body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      final users = (data['data'] as List)
          .map((user) => User.fromJson(user))
          .toList();
      print('ApiService: Parsed ${users.length} users from locations');
      for (var user in users) {
        print(
          'User ${user.name}: posts=${user.postsCount}, products=${user.productsCount}, services=${user.servicesCount}, offers=${user.offersCount}',
        );
      }
      return users;
    } else {
      throw Exception(data['message'] ?? 'Failed to get users locations');
    }
  }

  Future<List<User>> getMapUsers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/map-users'),
      headers: _headers,
    );

    print('ApiService: Get map users response: ${response.statusCode}');
    print('ApiService: Get map users body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      final users = (data['data'] as List)
          .map((user) => User.fromJson(user))
          .toList();
      print('ApiService: Parsed ${users.length} users from map');
      for (var user in users) {
        print(
          'User ${user.name}: posts=${user.postsCount}, products=${user.productsCount}, services=${user.servicesCount}, offers=${user.offersCount}',
        );
      }
      return users;
    } else {
      throw Exception(data['message'] ?? 'Failed to get map users');
    }
  }

  Future<List<User>> getSpecificUser(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/specific-user/$userId'),
      headers: _headers,
    );

    print('ApiService: Get specific user response: ${response.statusCode}');
    print('ApiService: Get specific user body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      final users = (data['data'] as List)
          .map((user) => User.fromJson(user))
          .toList();
      print('ApiService: Parsed ${users.length} users for specific user');
      for (var user in users) {
        print(
          'User ${user.name}: posts=${user.postsCount}, products=${user.productsCount}, services=${user.servicesCount}, offers=${user.offersCount}',
        );
      }
      return users;
    } else {
      throw Exception(data['message'] ?? 'Failed to get specific user');
    }
  }

  // Message endpoints
  Future<Message> sendMessage(int receiverId, String message) async {
    final response = await http.post(
      Uri.parse('$baseUrl/messages'),
      headers: _headers,
      body: jsonEncode({'receiver_id': receiverId, 'message': message}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201 && data['success']) {
      return Message.fromJson(data['data']);
    } else {
      throw Exception(data['message'] ?? 'Failed to send message');
    }
  }

  Future<List<Message>> getConversation(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/conversations/$userId'),
      headers: _headers,
    );

    print(
      'ApiService: Get conversation response status: ${response.statusCode}',
    );
    print('ApiService: Get conversation response body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      final messages = (data['data'] as List).map((message) {
        print('ApiService: Message JSON: $message');
        return Message.fromJson(message);
      }).toList();

      print('ApiService: Parsed ${messages.length} messages');
      for (var message in messages) {
        print(
          'ApiService: Message ${message.id}: sender=${message.sender?.name}, receiver=${message.receiver?.name}',
        );
      }

      return messages;
    } else {
      throw Exception(data['message'] ?? 'Failed to get conversation');
    }
  }

  Future<List<Map<String, dynamic>>> getNewMessages(int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/messages/new/$userId'),
      headers: _headers,
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      return List<Map<String, dynamic>>.from(data['data'] ?? []);
    } else {
      // Return empty list if no new messages or error
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getConversations() async {
    final response = await http.get(
      Uri.parse('$baseUrl/conversations'),
      headers: _headers,
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      return List<Map<String, dynamic>>.from(data['data']);
    } else {
      throw Exception(data['message'] ?? 'Failed to get conversations');
    }
  }

  Future<void> markMessageAsRead(int messageId) async {
    final response = await http.put(
      Uri.parse('$baseUrl/messages/$messageId/read'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to mark message as read');
    }
  }

  Future<void> markConversationAsRead(int userId) async {
    final response = await http.put(
      Uri.parse('$baseUrl/conversations/$userId/read'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to mark conversation as read');
    }
  }

  // Privacy Settings
  Future<Map<String, dynamic>> getPrivacySettings(int contactId) async {
    print('ApiService: Getting privacy settings for contact $contactId');
    print('ApiService: Current token: $_token');
    print('ApiService: Headers: $_headers');

    final response = await http.get(
      Uri.parse('$baseUrl/privacy/$contactId'),
      headers: _headers,
    );

    print('ApiService: Response status: ${response.statusCode}');
    print('ApiService: Response body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      print(
        'ApiService: Privacy settings retrieved successfully: ${data['data']}',
      );
      return data['data'];
    } else {
      print('ApiService: Error getting privacy settings: ${data['message']}');
      throw Exception(data['message'] ?? 'Failed to get privacy settings');
    }
  }

  // Get privacy settings that the contact grants to the current user
  Future<Map<String, dynamic>> getContactPrivacySettings(int contactId) async {
    print(
      'ApiService: Getting contact privacy settings for contact $contactId',
    );
    print('ApiService: Current token: $_token');
    print('ApiService: Headers: $_headers');

    final response = await http.get(
      Uri.parse('$baseUrl/privacy/contact/$contactId'),
      headers: _headers,
    );

    print('ApiService: Response status: ${response.statusCode}');
    print('ApiService: Response body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      print(
        'ApiService: Contact privacy settings retrieved successfully: ${data['data']}',
      );
      return data['data'];
    } else {
      print(
        'ApiService: Error getting contact privacy settings: ${data['message']}',
      );
      throw Exception(
        data['message'] ?? 'Failed to get contact privacy settings',
      );
    }
  }

  Future<Map<String, dynamic>> updateMyPrivacySettings(
    int contactId,
    Map<String, dynamic> settings,
  ) async {
    print(
      'ApiService: Updating my privacy settings for contact $contactId with settings: $settings',
    );
    print('ApiService: Current token: $_token');
    print('ApiService: Headers: $_headers');

    print(
      'ApiService: Sending PUT request to: $baseUrl/privacy/my-settings/$contactId',
    );
    print('ApiService: Request body: ${jsonEncode(settings)}');

    final response = await http.put(
      Uri.parse('$baseUrl/privacy/my-settings/$contactId'),
      headers: _headers,
      body: jsonEncode(settings),
    );

    print('ApiService: Update response status: ${response.statusCode}');
    print('ApiService: Update response body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      print(
        'ApiService: My privacy settings updated successfully: ${data['data']}',
      );
      return {'success': true, 'data': data['data']};
    } else {
      print(
        'ApiService: Error updating my privacy settings: ${data['message']}',
      );
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update my privacy settings',
      };
    }
  }

  Future<Map<String, dynamic>> getTheirPrivacySettings(int contactId) async {
    print('ApiService: Getting their privacy settings for contact $contactId');
    print('ApiService: Current token: $_token');
    print('ApiService: Headers: $_headers');

    final response = await http.get(
      Uri.parse('$baseUrl/privacy/their-settings/$contactId'),
      headers: _headers,
    );

    print('ApiService: Response status: ${response.statusCode}');
    print('ApiService: Response body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      print(
        'ApiService: Their privacy settings retrieved successfully: ${data['data']}',
      );
      return data['data'];
    } else {
      print(
        'ApiService: Error getting their privacy settings: ${data['message']}',
      );
      throw Exception(
        data['message'] ?? 'Failed to get their privacy settings',
      );
    }
  }

  Future<List<Map<String, dynamic>>> getAllPrivacySettings() async {
    final response = await http.get(
      Uri.parse('$baseUrl/privacy'),
      headers: _headers,
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      return List<Map<String, dynamic>>.from(data['data'] ?? []);
    } else {
      throw Exception(data['message'] ?? 'Failed to get privacy settings');
    }
  }

  // Message Status
  Future<Map<String, dynamic>> getMessageStatus(int contactId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/messages/status/$contactId'),
      headers: _headers,
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      return data['data'];
    } else {
      throw Exception(data['message'] ?? 'Failed to get message status');
    }
  }

  Future<void> markMessagesAsRead(int senderId) async {
    final response = await http.put(
      Uri.parse('$baseUrl/messages/read/$senderId'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to mark messages as read');
    }
  }

  Future<void> markMessagesAsDelivered(int senderId) async {
    final response = await http.put(
      Uri.parse('$baseUrl/messages/delivered/$senderId'),
      headers: _headers,
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(
        data['message'] ?? 'Failed to mark messages as delivered',
      );
    }
  }

  // Typing indicator endpoints
  Future<void> sendTypingStatus(int recipientId, bool isTyping) async {
    print(
      'ApiService: sendTypingStatus - recipientId: $recipientId, isTyping: $isTyping',
    );
    final response = await http.post(
      Uri.parse('$baseUrl/typing-status'),
      headers: _headers,
      body: jsonEncode({'recipient_id': recipientId, 'is_typing': isTyping}),
    );

    print(
      'ApiService: sendTypingStatus - response status: ${response.statusCode}',
    );
    print('ApiService: sendTypingStatus - response body: ${response.body}');

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to send typing status');
    }
  }

  Future<List<Map<String, dynamic>>> getTypingIndicators(int userId) async {
    print('ApiService: getTypingIndicators - userId: $userId');
    final response = await http.get(
      Uri.parse('$baseUrl/typing-indicators/$userId'),
      headers: _headers,
    );

    print(
      'ApiService: getTypingIndicators - response status: ${response.statusCode}',
    );
    print('ApiService: getTypingIndicators - response body: ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      final indicators = List<Map<String, dynamic>>.from(data['data'] ?? []);
      print(
        'ApiService: getTypingIndicators - found ${indicators.length} indicators',
      );
      return indicators;
    } else {
      // Return empty list if no typing indicators or error
      print('ApiService: getTypingIndicators - no indicators or error');
      return [];
    }
  }

  // Privacy settings real-time endpoints
  Future<void> updatePrivacySettings(
    int contactId,
    Map<String, bool> settings,
  ) async {
    print(
      'ApiService: updatePrivacySettings - contactId: $contactId, settings: $settings',
    );
    final response = await http.post(
      Uri.parse('$baseUrl/privacy-settings/update'),
      headers: _headers,
      body: jsonEncode({'contact_id': contactId, 'settings': settings}),
    );

    print(
      'ApiService: updatePrivacySettings - response status: ${response.statusCode}',
    );
    print(
      'ApiService: updatePrivacySettings - response body: ${response.body}',
    );

    if (response.statusCode != 200) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to update privacy settings');
    }
  }

  Future<List<Map<String, dynamic>>> getPrivacySettingsUpdates(
    int contactId,
  ) async {
    print('ApiService: getPrivacySettingsUpdates - contactId: $contactId');
    final response = await http.get(
      Uri.parse('$baseUrl/privacy-settings/updates/$contactId'),
      headers: _headers,
    );

    print(
      'ApiService: getPrivacySettingsUpdates - response status: ${response.statusCode}',
    );
    print(
      'ApiService: getPrivacySettingsUpdates - response body: ${response.body}',
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success']) {
      final updates = List<Map<String, dynamic>>.from(data['data'] ?? []);
      print(
        'ApiService: getPrivacySettingsUpdates - found ${updates.length} updates',
      );
      return updates;
    } else {
      print('ApiService: getPrivacySettingsUpdates - no updates or error');
      return [];
    }
  }

  // Get user product statistics
  Future<Map<String, int>> getUserProductStats(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/$userId/product-stats'),
        headers: _headers,
      );

      print(
        'ApiService: Get user product stats response: ${response.statusCode}',
      );
      print('ApiService: Get user product stats body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return {
            'posts': data['posts_count'] ?? 0,
            'products': data['products_count'] ?? 0,
            'services': data['services_count'] ?? 0,
            'offers': data['offers_count'] ?? 0,
          };
        }
      }
    } catch (e) {
      print('ApiService: Error getting user product stats: $e');
    }

    // Return default values if API fails
    return {'posts': 0, 'products': 0, 'services': 0, 'offers': 0};
  }

  // Product CRUD operations
  Future<List<Map<String, dynamic>>> getProducts() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products'),
        headers: _headers,
      );

      print('ApiService: Get products response: ${response.statusCode}');
      print('ApiService: Get products body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
    } catch (e) {
      print('ApiService: Error getting products: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>?> createProduct(
    Map<String, dynamic> productData,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: _headers,
        body: json.encode(productData),
      );

      print('ApiService: Create product response: ${response.statusCode}');
      print('ApiService: Create product body: ${response.body}');

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['data'];
        }
      }
    } catch (e) {
      print('ApiService: Error creating product: $e');
    }
    return null;
  }

  Future<Map<String, dynamic>?> updateProduct(
    int productId,
    Map<String, dynamic> productData,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/products/$productId'),
        headers: _headers,
        body: json.encode(productData),
      );

      print('ApiService: Update product response: ${response.statusCode}');
      print('ApiService: Update product body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['data'];
        }
      }
    } catch (e) {
      print('ApiService: Error updating product: $e');
    }
    return null;
  }

  Future<bool> deleteProduct(int productId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/products/$productId'),
        headers: _headers,
      );

      print('ApiService: Delete product response: ${response.statusCode}');
      print('ApiService: Delete product body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
    } catch (e) {
      print('ApiService: Error deleting product: $e');
    }
    return false;
  }

  Future<List<Map<String, dynamic>>> getProductsByType(String type) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/type/$type'),
        headers: _headers,
      );

      print(
        'ApiService: Get products by type response: ${response.statusCode}',
      );
      print('ApiService: Get products by type body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
    } catch (e) {
      print('ApiService: Error getting products by type: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getUserProductsByType(
    int userId,
    String type,
  ) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/$userId/products/type/$type'),
        headers: _headers,
      );

      print(
        'ApiService: Get user products by type response: ${response.statusCode}',
      );
      print('ApiService: Get user products by type body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
    } catch (e) {
      print('ApiService: Error getting user products by type: $e');
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getUserProducts(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/users/$userId/products'),
        headers: _headers,
      );

      print('ApiService: Get user products response: ${response.statusCode}');
      print('ApiService: Get user products body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
    } catch (e) {
      print('ApiService: Error getting user products: $e');
    }
    return [];
  }

  // Upload image to server
  Future<String?> uploadImage(File imageFile) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/upload-image'),
      );

      // Add headers
      final token = this.token;
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // Add image file
      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );

      print('ApiService: Uploading image: ${imageFile.path}');

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('ApiService: Upload image response: ${response.statusCode}');
      print('ApiService: Upload image body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['image_url'];
        }
      }
    } catch (e) {
      print('ApiService: Error uploading image: $e');
    }
    return null;
  }

  // Message management methods
  Future<bool> editMessage(String messageId, String newMessage) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/messages/$messageId/edit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({'message': newMessage}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
    } catch (e) {
      print('ApiService: Error editing message: $e');
    }
    return false;
  }

  Future<bool> deleteMessageForEveryone(String messageId) async {
    try {
      print('ApiService: Attempting to delete message $messageId for everyone');
      final response = await http.delete(
        Uri.parse('$baseUrl/messages/$messageId/for-everyone'),
        headers: {'Authorization': 'Bearer $token'},
      );

      print('ApiService: Delete response status: ${response.statusCode}');
      print('ApiService: Delete response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('ApiService: Delete success: ${data['success']}');
        return data['success'] == true;
      }
    } catch (e) {
      print('ApiService: Error deleting message for everyone: $e');
    }
    return false;
  }

  Future<bool> deleteConversation(String userId) async {
    try {
      print('ApiService: Attempting to delete conversation with user $userId');
      final response = await http.delete(
        Uri.parse('$baseUrl/conversations/$userId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      print(
        'ApiService: Delete conversation response status: ${response.statusCode}',
      );
      print('ApiService: Delete conversation response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('ApiService: Delete conversation success: ${data['success']}');
        return data['success'] == true;
      }
    } catch (e) {
      print('ApiService: Error deleting conversation: $e');
    }
    return false;
  }

  Future<bool> blockUser(String userId) async {
    try {
      print('ApiService: Attempting to block user $userId');
      final response = await http.post(
        Uri.parse('$baseUrl/users/$userId/block'),
        headers: {'Authorization': 'Bearer $token'},
      );

      print('ApiService: Block user response status: ${response.statusCode}');
      print('ApiService: Block user response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('ApiService: Block user success: ${data['success']}');
        return data['success'] == true;
      }
    } catch (e) {
      print('ApiService: Error blocking user: $e');
    }
    return false;
  }

  Future<bool> unblockUser(String userId) async {
    try {
      print('ApiService: Attempting to unblock user $userId');
      final response = await http.delete(
        Uri.parse('$baseUrl/users/$userId/block'),
        headers: {'Authorization': 'Bearer $token'},
      );

      print('ApiService: Unblock user response status: ${response.statusCode}');
      print('ApiService: Unblock user response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('ApiService: Unblock user success: ${data['success']}');
        return data['success'] == true;
      }
    } catch (e) {
      print('ApiService: Error unblocking user: $e');
    }
    return false;
  }

  Future<String?> uploadProfileImage(File imageFile) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/profile/upload-image'),
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.files.add(
        await http.MultipartFile.fromPath('profile_image', imageFile.path),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['image_url'];
        }
      }
    } catch (e) {
      print('Error uploading profile image: $e');
    }
    return null;
  }

  Future<String?> uploadPrivateImage(File imageFile, int index) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/profile/upload-private-image'),
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.files.add(
        await http.MultipartFile.fromPath('private_image', imageFile.path),
      );

      request.fields['image_index'] = index.toString();

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['image_url'];
        }
      }
    } catch (e) {
      print('Error uploading private image: $e');
    }
    return null;
  }

  // ID Verification methods
  Future<Map<String, dynamic>> getVerificationImages() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/verification/images'),
        headers: _headers,
      );

      print(
        'ApiService: Get verification images response: ${response.statusCode}',
      );
      print('ApiService: Get verification images body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['data'];
        }
      }
    } catch (e) {
      print('ApiService: Error getting verification images: $e');
    }

    // Return empty data if API fails
    return {'front_id_image': null, 'back_id_image': null};
  }

  Future<String?> uploadVerificationImage(File imageFile, String type) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/verification/upload-image'),
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.files.add(
        await http.MultipartFile.fromPath('verification_image', imageFile.path),
      );

      request.fields['image_type'] = type; // 'front' or 'back'

      print(
        'ApiService: Uploading verification image: ${imageFile.path}, type: $type',
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print(
        'ApiService: Upload verification image response: ${response.statusCode}',
      );
      print('ApiService: Upload verification image body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['image_url'];
        }
      }
    } catch (e) {
      print('ApiService: Error uploading verification image: $e');
      // إرجاع رسالة خطأ أكثر وضوحاً
      if (e.toString().contains('Failed to connect')) {
        print('ApiService: Connection failed - check server status');
      } else if (e.toString().contains('timeout')) {
        print('ApiService: Request timeout - server may be slow');
      }
    }
    return null;
  }

  Future<bool> deleteVerificationImage(String type) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/verification/delete-image/$type'),
        headers: _headers,
      );

      print(
        'ApiService: Delete verification image response: ${response.statusCode}',
      );
      print('ApiService: Delete verification image body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
    } catch (e) {
      print('ApiService: Error deleting verification image: $e');
    }
    return false;
  }
}
