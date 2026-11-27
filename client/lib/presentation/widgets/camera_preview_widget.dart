import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../../data/services/camera_service.dart';

class CameraPreviewWidget extends StatefulWidget {
  const CameraPreviewWidget({super.key});

  @override
  State<CameraPreviewWidget> createState() => _CameraPreviewWidgetState();
}

class _CameraPreviewWidgetState extends State<CameraPreviewWidget> {
  final CameraService _cameraService = CameraService();
  bool _isLoading = true;
  Offset? _position; // Will be set based on screen size

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    await _cameraService.initialize();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || !_cameraService.isInitialized || _cameraService.controller == null) {
      return const SizedBox.shrink(); 
    }

    final screenSize = MediaQuery.of(context).size;
    
    // Default position: bottom-right corner (above navigation buttons)
    final defaultPosition = Offset(
      screenSize.width - 110, // 90 (width) + 20 (margin)
      screenSize.height - 260, // Above the nav buttons
    );
    
    final currentPosition = _position ?? defaultPosition;

    return Positioned(
      left: currentPosition.dx,
      top: currentPosition.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _position = (_position ?? defaultPosition) + details.delta;
          });
        },
        child: _buildPreviewCard(),
      ),
    );
  }

  Widget _buildPreviewCard({bool isDragging = false}) {
    return Material(
      color: Colors.transparent,
      elevation: isDragging ? 10 : 5,
      child: Container(
        width: 90, // Smaller size
        height: 120,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withAlpha(80), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(100),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CameraPreview(_cameraService.controller!),
        ),
      ),
    );
  }
}
