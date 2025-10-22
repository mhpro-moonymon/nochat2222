import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../providers/riverpod/providers.dart';
import '../services/api_service.dart';
import '../widgets/base64_image_widget.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final VoidCallback? onLogout;

  const ProfileScreen({super.key, this.onLogout});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nicknameController = TextEditingController();
  final _genderController = TextEditingController();
  final _usernameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _bioController = TextEditingController();
  final _locationNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = false;
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;

  // Private images grid
  List<File?> _privateImages = [null, null, null, null];
  List<String?> _privateImageUrls = [null, null, null, null];

  // Animation controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _loadUserData();

    // Initialize animations
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );

    // Start animations
    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _genderController.dispose();
    _usernameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _bioController.dispose();
    _locationNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Text(
                  'اختيار صورة الملف الشخصي',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _buildImageOption(
                        icon: Icons.photo_library,
                        title: 'المعرض',
                        onTap: () {
                          Navigator.pop(context);
                          _pickImageFromSource(ImageSource.gallery);
                        },
                      ),
                    ),
                    Expanded(
                      child: _buildImageOption(
                        icon: Icons.camera_alt,
                        title: 'الكاميرا',
                        onTap: () {
                          Navigator.pop(context);
                          _pickImageFromSource(ImageSource.camera);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: Colors.blue),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImageFromSource(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
        _showSnackBar('تم اختيار الصورة بنجاح', Colors.green);
      }
    } catch (e) {
      _showSnackBar('خطأ في اختيار الصورة: $e', Colors.red);
    }
  }

  Future<void> _pickPrivateImage(int index) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Text(
                  'اختيار صورة خاصة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _buildImageOption(
                        icon: Icons.photo_library,
                        title: 'المعرض',
                        onTap: () {
                          Navigator.pop(context);
                          _pickPrivateImageFromSource(
                            ImageSource.gallery,
                            index,
                          );
                        },
                      ),
                    ),
                    Expanded(
                      child: _buildImageOption(
                        icon: Icons.camera_alt,
                        title: 'الكاميرا',
                        onTap: () {
                          Navigator.pop(context);
                          _pickPrivateImageFromSource(
                            ImageSource.camera,
                            index,
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickPrivateImageFromSource(
    ImageSource source,
    int index,
  ) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _privateImages[index] = File(image.path);
        });

        // Upload image to server
        final uploadedUrl = await ApiService.instance.uploadPrivateImage(
          _privateImages[index]!,
          index,
        );

        if (uploadedUrl != null) {
          setState(() {
            _privateImageUrls[index] = uploadedUrl;
          });

          // Update AuthProvider with new private image URL
          final currentUser = ref.read(currentUserProvider);
          final updatedUser = currentUser?.copyWith(
            privateImage1: index == 0 ? uploadedUrl : currentUser.privateImage1,
            privateImage2: index == 1 ? uploadedUrl : currentUser.privateImage2,
            privateImage3: index == 2 ? uploadedUrl : currentUser.privateImage3,
            privateImage4: index == 3 ? uploadedUrl : currentUser.privateImage4,
          );
          if (updatedUser != null) {
            ref.read(authProvider.notifier).setCurrentUser(updatedUser);
          }

          _showSnackBar('تم رفع الصورة الخاصة بنجاح', Colors.green);
        } else {
          _showSnackBar('فشل في رفع الصورة الخاصة', Colors.red);
        }
      }
    } catch (e) {
      _showSnackBar('خطأ في اختيار الصورة: $e', Colors.red);
    }
  }

  void _loadUserData() {
    final user = ref.read(currentUserProvider);

    if (user != null) {
      _nicknameController.text = user.nickname ?? '';
      _genderController.text = user.gender ?? '';
      _usernameController.text = user.username ?? '';
      _ageController.text = user.age?.toString() ?? '';
      _heightController.text = user.height?.toString() ?? '';
      _weightController.text = user.weight?.toString() ?? '';
      _bioController.text = user.bio ?? '';
      _locationNameController.text = user.locationName ?? '';
      _phoneController.text = user.phone ?? '';
      _emailController.text = user.email;
      _passwordController.text = '********';
      _obscurePassword = true;

      // Load private images
      _privateImageUrls[0] = user.privateImage1;
      _privateImageUrls[1] = user.privateImage2;
      _privateImageUrls[2] = user.privateImage3;
      _privateImageUrls[3] = user.privateImage4;
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    String? uploadedImageUrl;

    // Upload image first if selected
    if (_selectedImage != null) {
      uploadedImageUrl = await ApiService.instance.uploadProfileImage(
        _selectedImage!,
      );
      if (uploadedImageUrl == null) {
        _showSnackBar('فشل في رفع الصورة', Colors.red);
        return;
      }
    }

    final profileData = {
      'nickname': _nicknameController.text.trim().isEmpty
          ? null
          : _nicknameController.text.trim(),
      'gender': _genderController.text.trim().isEmpty
          ? null
          : _genderController.text.trim(),
      'username': _usernameController.text.trim().isEmpty
          ? null
          : _usernameController.text.trim().toLowerCase(),
      'age': _ageController.text.trim().isEmpty
          ? null
          : int.tryParse(_ageController.text.trim()),
      'height': _heightController.text.trim().isEmpty
          ? null
          : double.tryParse(_heightController.text.trim()),
      'weight': _weightController.text.trim().isEmpty
          ? null
          : double.tryParse(_weightController.text.trim()),
      'bio': _bioController.text.trim().isEmpty
          ? null
          : _bioController.text.trim(),
      'location_name': _locationNameController.text.trim().isEmpty
          ? null
          : _locationNameController.text.trim(),
      'phone': _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      'email': _emailController.text.trim(),
      'password': _passwordController.text.trim() == '********'
          ? null
          : _passwordController.text.trim(),
    };

    final success = await ref
        .read(authProvider.notifier)
        .updateProfile(profileData);

    if (success) {
      // Update user with new image URL if uploaded
      if (uploadedImageUrl != null) {
        final currentUser = ref.read(currentUserProvider);
        final updatedUser = currentUser?.copyWith(
          profileImage: uploadedImageUrl,
        );
        if (updatedUser != null) {
          ref.read(authProvider.notifier).setCurrentUser(updatedUser);
        }
      }

      // Update user with private images URLs
      final currentUser = ref.read(currentUserProvider);
      final updatedUser = currentUser?.copyWith(
        privateImage1: _privateImageUrls[0],
        privateImage2: _privateImageUrls[1],
        privateImage3: _privateImageUrls[2],
        privateImage4: _privateImageUrls[3],
      );
      if (updatedUser != null) {
        ref.read(authProvider.notifier).setCurrentUser(updatedUser);
      }

      setState(() {
        _selectedImage = null;
      });
      if (mounted) {
        _showSnackBar('تم حفظ الملف الشخصي بنجاح', Colors.green);
      }
    } else {
      if (mounted) {
        final error = ref.read(authErrorProvider);
        _showSnackBar(error ?? 'حدث خطأ', Colors.red);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'الملف الشخصي',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.blue[600],
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildBody(context, user),
              ),
            ),
    );
  }

  Widget _buildBody(BuildContext context, user) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header Card
            _buildProfileHeaderCard(user),
            const SizedBox(height: 24),

            // Private Images Card
            _buildPrivateImagesCard(),
            const SizedBox(height: 24),

            // Personal Information Card
            _buildPersonalInfoCard(),
            const SizedBox(height: 24),

            // Contact Information Card
            _buildContactInfoCard(),
            const SizedBox(height: 24),

            // Action Buttons Card
            _buildActionButtonsCard(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeaderCard(user) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Profile Image
            Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.blue[400]!, Colors.blue[600]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(4),
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    child: _selectedImage != null
                        ? ClipOval(
                            child: Image.file(
                              _selectedImage!,
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          )
                        : user.profileImageBase64 != null
                        ? Base64ProfileImage(
                            base64Data: user.profileImageBase64!,
                            size: 100.0,
                          )
                        : user.profileImage != null
                        ? ClipOval(
                            child: Image.network(
                              ApiService.buildImageUrl(user.profileImage!),
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return Container(
                                      width: 100,
                                      height: 100,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.blue,
                                        ),
                                      ),
                                    );
                                  },
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 100,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    (user.nickname ?? user.name)
                                        .substring(0, 1)
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                        : Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              (user.nickname ?? user.name)
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                  ),
                ),
                // Camera Button
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue[600],
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // User Info
            Text(
              user.nickname ?? user.name,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              user.email.startsWith('anonymous_') ? 'مستخدم مجهول' : user.email,
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 16),

            // Status Badges
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (user.email.startsWith('anonymous_'))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange[100],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.orange[300]!),
                    ),
                    child: Text(
                      'مستخدم مجهول',
                      style: TextStyle(
                        color: Colors.orange[700],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                if (user.email.startsWith('anonymous_'))
                  const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: user.isOnline ? Colors.green[100] : Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: user.isOnline
                          ? Colors.green[300]!
                          : Colors.grey[300]!,
                    ),
                  ),
                  child: Text(
                    user.isOnline ? 'متصل' : 'غير متصل',
                    style: TextStyle(
                      color: user.isOnline
                          ? Colors.green[700]
                          : Colors.grey[700],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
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

  Widget _buildPrivateImagesCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.photo_library, color: Colors.blue[600], size: 24),
                const SizedBox(width: 8),
                const Text(
                  'الصور الخاصة',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1,
              ),
              itemCount: 4,
              itemBuilder: (context, index) {
                return _buildPrivateImageBox(index);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalInfoCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.person, color: Colors.blue[600], size: 24),
                const SizedBox(width: 8),
                const Text(
                  'المعلومات الشخصية',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildModernTextField(
              label: 'الاسم المستعار',
              controller: _nicknameController,
              icon: Icons.badge,
            ),
            const SizedBox(height: 16),
            _buildGenderField(),
            const SizedBox(height: 16),
            _buildModernTextField(
              label: 'اسم المستخدم',
              controller: _usernameController,
              icon: Icons.alternate_email,
              validator: (value) {
                if (value != null && value.isNotEmpty) {
                  if (value.length < 3) {
                    return 'اسم المستخدم يجب أن يكون 3 أحرف على الأقل';
                  }
                  if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value)) {
                    return 'اسم المستخدم يمكن أن يحتوي على أحرف وأرقام و _ فقط';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildModernTextField(
              label: 'العمر',
              controller: _ageController,
              icon: Icons.cake,
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value != null && value.isNotEmpty) {
                  final age = int.tryParse(value);
                  if (age == null || age < 1 || age > 120) {
                    return 'يرجى إدخال عمر صحيح';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildModernTextField(
                    label: 'الطول (سم)',
                    controller: _heightController,
                    icon: Icons.height,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final height = double.tryParse(value);
                        if (height == null || height < 50 || height > 300) {
                          return 'يرجى إدخال طول صحيح';
                        }
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildModernTextField(
                    label: 'الوزن (كغ)',
                    controller: _weightController,
                    icon: Icons.monitor_weight,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        final weight = double.tryParse(value);
                        if (weight == null || weight < 20 || weight > 500) {
                          return 'يرجى إدخال وزن صحيح';
                        }
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildModernTextField(
              label: 'نبذة عني',
              controller: _bioController,
              icon: Icons.info,
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            _buildModernTextField(
              label: 'اسم الموقع',
              controller: _locationNameController,
              icon: Icons.location_on,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactInfoCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.contact_phone, color: Colors.blue[600], size: 24),
                const SizedBox(width: 8),
                const Text(
                  'معلومات الاتصال',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildModernTextField(
              label: 'البريد الإلكتروني',
              controller: _emailController,
              icon: Icons.email,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'يرجى إدخال البريد الإلكتروني';
                }
                if (!value.contains('@')) {
                  return 'يرجى إدخال بريد إلكتروني صحيح';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildModernTextField(
              label: 'رقم الهاتف',
              controller: _phoneController,
              icon: Icons.phone,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            _buildPasswordField(),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtonsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Save Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[600],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.save, size: 24),
                label: const Text(
                  'حفظ التعديلات',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Refresh Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () {
                  _loadUserData();
                  _showSnackBar('تم إعادة تحميل البيانات', Colors.blue);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange[100],
                  foregroundColor: Colors.orange[700],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.orange[300]!),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.refresh, size: 24),
                label: const Text(
                  'إعادة تحميل البيانات',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Logout Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: widget.onLogout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[100],
                  foregroundColor: Colors.red[700],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.red[300]!),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.logout, size: 24),
                label: const Text(
                  'تسجيل الخروج',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.blue[600]),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue[600]!, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        filled: true,
        fillColor: Colors.grey[50],
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      validator: (value) {
        if (value != null && value.isNotEmpty && value != '********') {
          if (value.length < 6) {
            return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
          }
        }
        return null;
      },
      onTap: () {
        if (_passwordController.text == '********') {
          _passwordController.clear();
        }
      },
      decoration: InputDecoration(
        labelText: 'كلمة المرور',
        prefixIcon: Icon(Icons.lock, color: Colors.blue[600]),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility : Icons.visibility_off,
            color: Colors.blue[600],
          ),
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue[600]!, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        filled: true,
        fillColor: Colors.grey[50],
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintText: 'أدخل كلمة المرور الجديدة (اتركها فارغة للاحتفاظ بالحالية)',
      ),
    );
  }

  Widget _buildPrivateImageBox(int index) {
    return GestureDetector(
      onTap: () => _pickPrivateImage(index),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey[300]!,
            width: 2,
            style: BorderStyle.solid,
          ),
        ),
        child: _privateImages[index] != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  _privateImages[index]!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
              )
            : _getPrivateImageBase64(index) != null
            ? Base64PrivateImage(
                base64Data: _getPrivateImageBase64(index),
                width: double.infinity,
                height: double.infinity,
              )
            : _privateImageUrls[index] != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  ApiService.buildImageUrl(_privateImageUrls[index]!),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      color: Colors.grey[200],
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.blue),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[200],
                      child: const Icon(
                        Icons.error,
                        color: Colors.red,
                        size: 40,
                      ),
                    );
                  },
                ),
              )
            : Container(
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate,
                        size: 32,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'إضافة صورة',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildGenderField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'الجنس',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Row(
            children: [
              Expanded(
                child: RadioListTile<String>(
                  title: const Text('ذكر'),
                  value: 'male',
                  groupValue: _genderController.text.isEmpty
                      ? null
                      : _genderController.text,
                  onChanged: (String? value) {
                    setState(() {
                      _genderController.text = value ?? '';
                    });
                  },
                  activeColor: Colors.blue[600],
                ),
              ),
              Expanded(
                child: RadioListTile<String>(
                  title: const Text('أنثى'),
                  value: 'female',
                  groupValue: _genderController.text.isEmpty
                      ? null
                      : _genderController.text,
                  onChanged: (String? value) {
                    setState(() {
                      _genderController.text = value ?? '';
                    });
                  },
                  activeColor: Colors.blue[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String? _getPrivateImageBase64(int index) {
    final user = ref.read(currentUserProvider);
    if (user == null) return null;

    switch (index) {
      case 0:
        return user.privateImage1Base64;
      case 1:
        return user.privateImage2Base64;
      case 2:
        return user.privateImage3Base64;
      case 3:
        return user.privateImage4Base64;
      default:
        return null;
    }
  }
}
