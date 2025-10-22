import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../services/base64_image_service.dart';

class Base64ImageWidget extends StatelessWidget {
  final String? base64Data;
  final String? filename;
  final String? token;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  const Base64ImageWidget({
    Key? key,
    this.base64Data,
    this.filename,
    this.token,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (base64Data != null) {
      return _buildFromBase64();
    } else if (filename != null && token != null) {
      return _buildFromServer();
    } else {
      return errorWidget ?? _defaultErrorWidget();
    }
  }

  Widget _buildFromBase64() {
    try {
      Uint8List bytes = Base64ImageService.base64ToUint8List(base64Data!)!;
      if (bytes != null) {
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) {
            return errorWidget ?? _defaultErrorWidget();
          },
        );
      } else {
        return errorWidget ?? _defaultErrorWidget();
      }
    } catch (e) {
      return errorWidget ?? _defaultErrorWidget();
    }
  }

  Widget _buildFromServer() {
    return FutureBuilder<String?>(
      future: Base64ImageService.getBase64Image(
        filename: filename!,
        token: token!,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return placeholder ?? _defaultPlaceholder();
        } else if (snapshot.hasData && snapshot.data != null) {
          Uint8List? bytes = Base64ImageService.base64ToUint8List(
            snapshot.data!,
          );
          if (bytes != null) {
            return Image.memory(
              bytes,
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (context, error, stackTrace) {
                return errorWidget ?? _defaultErrorWidget();
              },
            );
          } else {
            return errorWidget ?? _defaultErrorWidget();
          }
        } else {
          return errorWidget ?? _defaultErrorWidget();
        }
      },
    );
  }

  Widget _defaultPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _defaultErrorWidget() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: const Icon(Icons.error, color: Colors.red),
    );
  }
}

/// Widget for displaying profile images with base64
class Base64ProfileImage extends StatelessWidget {
  final String? base64Data;
  final String? filename;
  final String? token;
  final double size;
  final BoxFit fit;

  const Base64ProfileImage({
    Key? key,
    this.base64Data,
    this.filename,
    this.token,
    this.size = 50.0,
    this.fit = BoxFit.cover,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Base64ImageWidget(
        base64Data: base64Data,
        filename: filename,
        token: token,
        width: size,
        height: size,
        fit: fit,
        placeholder: Container(
          width: size,
          height: size,
          color: Colors.grey[300],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: Container(
          width: size,
          height: size,
          color: Colors.grey[300],
          child: const Icon(Icons.person, color: Colors.grey),
        ),
      ),
    );
  }
}

/// Widget for displaying private images with base64
class Base64PrivateImage extends StatelessWidget {
  final String? base64Data;
  final String? filename;
  final String? token;
  final double? width;
  final double? height;
  final BoxFit fit;

  const Base64PrivateImage({
    Key? key,
    this.base64Data,
    this.filename,
    this.token,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8.0),
      child: Base64ImageWidget(
        base64Data: base64Data,
        filename: filename,
        token: token,
        width: width,
        height: height,
        fit: fit,
        placeholder: Container(
          width: width,
          height: height,
          color: Colors.grey[300],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: Container(
          width: width,
          height: height,
          color: Colors.grey[300],
          child: const Icon(Icons.image, color: Colors.grey),
        ),
      ),
    );
  }
}
