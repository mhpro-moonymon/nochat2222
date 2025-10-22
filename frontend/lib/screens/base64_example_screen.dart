import 'package:flutter/material.dart';
import '../models/user.dart';
import '../widgets/base64_image_widget.dart';
import '../services/base64_image_service.dart';

class Base64ExampleScreen extends StatefulWidget {
  final User user;
  final String token;

  const Base64ExampleScreen({Key? key, required this.user, required this.token})
    : super(key: key);

  @override
  State<Base64ExampleScreen> createState() => _Base64ExampleScreenState();
}

class _Base64ExampleScreenState extends State<Base64ExampleScreen> {
  bool _isUploading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Base64 Images Example'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Image Section
            _buildSection(
              title: 'Profile Image',
              child: Row(
                children: [
                  // Current profile image
                  Base64ProfileImage(
                    base64Data: widget.user.profileImageBase64,
                    size: 80.0,
                  ),
                  const SizedBox(width: 16),
                  // Upload new profile image button
                  ElevatedButton.icon(
                    onPressed: _isUploading ? null : _uploadProfileImage,
                    icon: _isUploading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.camera_alt),
                    label: Text(_isUploading ? 'Uploading...' : 'Upload'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Private Images Section
            _buildSection(
              title: 'Private Images',
              child: Column(
                children: [
                  // Private Image 1
                  if (widget.user.privateImage1Base64 != null)
                    _buildPrivateImageRow(
                      title: 'Private Image 1',
                      base64Data: widget.user.privateImage1Base64,
                      onUpload: () => _uploadPrivateImage(1),
                    ),

                  // Private Image 2
                  if (widget.user.privateImage2Base64 != null)
                    _buildPrivateImageRow(
                      title: 'Private Image 2',
                      base64Data: widget.user.privateImage2Base64,
                      onUpload: () => _uploadPrivateImage(2),
                    ),

                  // Private Image 3
                  if (widget.user.privateImage3Base64 != null)
                    _buildPrivateImageRow(
                      title: 'Private Image 3',
                      base64Data: widget.user.privateImage3Base64,
                      onUpload: () => _uploadPrivateImage(3),
                    ),

                  // Private Image 4
                  if (widget.user.privateImage4Base64 != null)
                    _buildPrivateImageRow(
                      title: 'Private Image 4',
                      base64Data: widget.user.privateImage4Base64,
                      onUpload: () => _uploadPrivateImage(4),
                    ),

                  // Add new private image button
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _isUploading ? null : _uploadPrivateImage,
                    icon: _isUploading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_photo_alternate),
                    label: Text(
                      _isUploading ? 'Uploading...' : 'Add Private Image',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // User Info Section
            _buildSection(
              title: 'User Information',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Name', widget.user.name),
                  _buildInfoRow('Email', widget.user.email),
                  _buildInfoRow(
                    'Age',
                    widget.user.age?.toString() ?? 'Not specified',
                  ),
                  _buildInfoRow('Bio', widget.user.bio ?? 'No bio'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _buildPrivateImageRow({
    required String title,
    required String? base64Data,
    required VoidCallback onUpload,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Base64PrivateImage(
                  base64Data: base64Data,
                  width: 100,
                  height: 100,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: _isUploading ? null : onUpload,
            child: Text(_isUploading ? 'Uploading...' : 'Replace'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _uploadProfileImage() async {
    setState(() {
      _isUploading = true;
    });

    try {
      final result = await Base64ImageService.pickAndUploadImage(
        type: 'profile',
        token: widget.token,
      );

      if (result != null && result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile image uploaded successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        // Refresh the screen or update the user data
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload profile image'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  Future<void> _uploadPrivateImage([int? imageNumber]) async {
    setState(() {
      _isUploading = true;
    });

    try {
      final result = await Base64ImageService.pickAndUploadImage(
        type: 'private',
        token: widget.token,
      );

      if (result != null && result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Private image uploaded successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        // Refresh the screen or update the user data
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload private image'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }
}
