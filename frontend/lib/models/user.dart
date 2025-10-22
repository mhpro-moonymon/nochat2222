class User {
  final int id;
  final String name;
  final String email;
  final String? gender;
  final String? username;
  final String? nickname;
  final int? age;
  final double? height;
  final double? weight;
  final String? bio;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final String? locationName;
  final bool isOnline;
  final DateTime? lastSeen;
  final DateTime? lastLocationUpdate;
  final int? postsCount;
  final int? productsCount;
  final int? servicesCount;
  final int? offersCount;
  final String? profileImage;
  final String? privateImage1;
  final String? privateImage2;
  final String? privateImage3;
  final String? privateImage4;
  final String? profileImageBase64;
  final String? privateImage1Base64;
  final String? privateImage2Base64;
  final String? privateImage3Base64;
  final String? privateImage4Base64;
  final String? frontIdImage;
  final String? backIdImage;
  final bool isVerified;
  final String? verificationStatus;
  final bool isAnonymous;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.gender,
    this.username,
    this.nickname,
    this.age,
    this.height,
    this.weight,
    this.bio,
    this.phone,
    this.latitude,
    this.longitude,
    this.locationName,
    this.isOnline = false,
    this.lastSeen,
    this.lastLocationUpdate,
    this.postsCount,
    this.productsCount,
    this.servicesCount,
    this.offersCount,
    this.profileImage,
    this.privateImage1,
    this.privateImage2,
    this.privateImage3,
    this.privateImage4,
    this.profileImageBase64,
    this.privateImage1Base64,
    this.privateImage2Base64,
    this.privateImage3Base64,
    this.privateImage4Base64,
    this.frontIdImage,
    this.backIdImage,
    this.isVerified = false,
    this.verificationStatus,
    this.isAnonymous = false,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: int.tryParse(json['id'].toString()) ?? 0,
      name: json['name'] ?? 'مستخدم مجهول',
      email: json['email'] ?? 'anonymous@temp.com',
      gender: json['gender'],
      username: json['username'],
      nickname: json['nickname'],
      age: json['age'] != null ? int.tryParse(json['age'].toString()) : null,
      height: json['height'] != null
          ? double.tryParse(json['height'].toString())
          : null,
      weight: json['weight'] != null
          ? double.tryParse(json['weight'].toString())
          : null,
      bio: json['bio'],
      phone: json['phone'],
      latitude: json['latitude'] != null
          ? double.tryParse(json['latitude'].toString())
          : null,
      longitude: json['longitude'] != null
          ? double.tryParse(json['longitude'].toString())
          : null,
      locationName: json['location_name'],
      isOnline: json['is_online'] ?? false,
      lastSeen: json['last_seen'] != null
          ? DateTime.parse(json['last_seen'])
          : null,
      lastLocationUpdate: json['last_location_update'] != null
          ? DateTime.parse(json['last_location_update'])
          : null,
      postsCount: json['posts_count'] != null
          ? int.tryParse(json['posts_count'].toString())
          : null,
      productsCount: json['products_count'] != null
          ? int.tryParse(json['products_count'].toString())
          : null,
      servicesCount: json['services_count'] != null
          ? int.tryParse(json['services_count'].toString())
          : null,
      offersCount: json['offers_count'] != null
          ? int.tryParse(json['offers_count'].toString())
          : null,
      profileImage: json['profile_image'],
      privateImage1: json['private_image_1'],
      privateImage2: json['private_image_2'],
      privateImage3: json['private_image_3'],
      privateImage4: json['private_image_4'],
      profileImageBase64: json['profile_image_base64'],
      privateImage1Base64: json['private_image_1_base64'],
      privateImage2Base64: json['private_image_2_base64'],
      privateImage3Base64: json['private_image_3_base64'],
      privateImage4Base64: json['private_image_4_base64'],
      frontIdImage: json['front_id_image'],
      backIdImage: json['back_id_image'],
      isVerified: json['is_verified'] ?? false,
      verificationStatus: json['verification_status'],
      isAnonymous: json['is_anonymous'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'gender': gender,
      'username': username,
      'nickname': nickname,
      'age': age,
      'height': height,
      'weight': weight,
      'bio': bio,
      'phone': phone,
      'latitude': latitude,
      'longitude': longitude,
      'location_name': locationName,
      'is_online': isOnline,
      'last_seen': lastSeen?.toIso8601String(),
      'last_location_update': lastLocationUpdate?.toIso8601String(),
      'posts_count': postsCount,
      'products_count': productsCount,
      'services_count': servicesCount,
      'offers_count': offersCount,
      'profile_image': profileImage,
      'private_image_1': privateImage1,
      'private_image_2': privateImage2,
      'private_image_3': privateImage3,
      'private_image_4': privateImage4,
      'profile_image_base64': profileImageBase64,
      'private_image_1_base64': privateImage1Base64,
      'private_image_2_base64': privateImage2Base64,
      'private_image_3_base64': privateImage3Base64,
      'private_image_4_base64': privateImage4Base64,
      'front_id_image': frontIdImage,
      'back_id_image': backIdImage,
      'is_verified': isVerified,
      'verification_status': verificationStatus,
      'is_anonymous': isAnonymous,
    };
  }

  User copyWith({
    int? id,
    String? name,
    String? email,
    String? gender,
    String? username,
    String? nickname,
    int? age,
    double? height,
    double? weight,
    String? bio,
    String? phone,
    double? latitude,
    double? longitude,
    String? locationName,
    bool? isOnline,
    DateTime? lastSeen,
    DateTime? lastLocationUpdate,
    int? postsCount,
    int? productsCount,
    int? servicesCount,
    int? offersCount,
    String? profileImage,
    String? privateImage1,
    String? privateImage2,
    String? privateImage3,
    String? privateImage4,
    String? profileImageBase64,
    String? privateImage1Base64,
    String? privateImage2Base64,
    String? privateImage3Base64,
    String? privateImage4Base64,
    String? frontIdImage,
    String? backIdImage,
    bool? isVerified,
    String? verificationStatus,
    bool? isAnonymous,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      gender: gender ?? this.gender,
      username: username ?? this.username,
      nickname: nickname ?? this.nickname,
      age: age ?? this.age,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      bio: bio ?? this.bio,
      phone: phone ?? this.phone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationName: locationName ?? this.locationName,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      lastLocationUpdate: lastLocationUpdate ?? this.lastLocationUpdate,
      postsCount: postsCount ?? this.postsCount,
      productsCount: productsCount ?? this.productsCount,
      servicesCount: servicesCount ?? this.servicesCount,
      offersCount: offersCount ?? this.offersCount,
      profileImage: profileImage ?? this.profileImage,
      privateImage1: privateImage1 ?? this.privateImage1,
      privateImage2: privateImage2 ?? this.privateImage2,
      privateImage3: privateImage3 ?? this.privateImage3,
      privateImage4: privateImage4 ?? this.privateImage4,
      profileImageBase64: profileImageBase64 ?? this.profileImageBase64,
      privateImage1Base64: privateImage1Base64 ?? this.privateImage1Base64,
      privateImage2Base64: privateImage2Base64 ?? this.privateImage2Base64,
      privateImage3Base64: privateImage3Base64 ?? this.privateImage3Base64,
      privateImage4Base64: privateImage4Base64 ?? this.privateImage4Base64,
      frontIdImage: frontIdImage ?? this.frontIdImage,
      backIdImage: backIdImage ?? this.backIdImage,
      isVerified: isVerified ?? this.isVerified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      isAnonymous: isAnonymous ?? this.isAnonymous,
    );
  }
}
