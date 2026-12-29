
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import '../services/food_recognition_service.dart';

class FoodPhotoScannerScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<String>? onPhotoCaptured;

  const FoodPhotoScannerScreen({
    super.key,
    required this.onBack,
    this.onPhotoCaptured,
  });

  @override
  State<FoodPhotoScannerScreen> createState() =>
      _FoodPhotoScannerScreenState();
}

class _FoodPhotoScannerScreenState
    extends State<FoodPhotoScannerScreen> {
  static const Color orange = Color(0xFFFF6538);

  final ImagePicker _picker = ImagePicker();
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _loading = true;
  bool _capturing = false;
  bool _pickingFromGallery = false;
  bool _cropping = false;
  bool _continuing = false;
  bool _photoFromGallery = false;
  String? _error;
  String? _photoPath;
  int _cameraIndex = 0;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw CameraException(
          'no_camera',
          'No camera was found on this device.',
        );
      }

      _cameras = cameras;

      final backCameraIndex = cameras.indexWhere(
            (camera) =>
        camera.lensDirection == CameraLensDirection.back,
      );

      _cameraIndex = backCameraIndex >= 0
          ? backCameraIndex
          : 0;

      await _startCamera(_cameraIndex);
    } on CameraException catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.description ??
            'Unable to open the camera.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error =
        'Camera unavailable. Check permissions and try again.';
      });
    }
  }

  Future<void> _startCamera(int index) async {
    final oldController = _controller;
    _controller = null;

    if (oldController != null) {
      await oldController.dispose();
    }

    final controller = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _cameraIndex = index;
        _loading = false;
        _error = null;
      });
    } on CameraException catch (e) {
      await controller.dispose();

      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.code == 'CameraAccessDenied'
            ? 'Camera permission was denied. Enable it in your phone settings.'
            : e.description ?? 'Unable to start the camera.';
      });
    } catch (e) {
      await controller.dispose();

      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = 'Unable to start the camera.';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 ||
        _capturing ||
        _loading ||
        _photoPath != null) {
      return;
    }

    setState(() {
      _loading = true;
    });

    final nextIndex =
        (_cameraIndex + 1) % _cameras.length;

    await _startCamera(nextIndex);
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;

    if (controller == null ||
        !controller.value.isInitialized ||
        _capturing ||
        _loading) {
      return;
    }

    setState(() {
      _capturing = true;
    });

    try {
      final photo = await controller.takePicture();

      if (!mounted) return;

      setState(() {
        _photoPath = photo.path;
        _photoFromGallery = false;
        _capturing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _capturing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to capture photo. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> _pickFromGallery() async {
    if (_pickingFromGallery || _capturing || _continuing) return;

    setState(() {
      _pickingFromGallery = true;
    });

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (picked == null) {
        if (mounted) setState(() => _pickingFromGallery = false);
        return;
      }

      await FoodRecognitionService.validateImageFile(picked.path);
      if (!mounted) return;
      setState(() {
        _photoPath = picked.path;
        _photoFromGallery = true;
        _pickingFromGallery = false;
      });
    } on FoodRecognitionException catch (e) {
      if (!mounted) return;
      setState(() => _pickingFromGallery = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() => _pickingFromGallery = false);
      final denied = e.code.toLowerCase().contains('denied');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            denied
                ? 'Photo library permission was denied. Enable it in your device settings to select a meal photo.'
                : 'Could not open your photo gallery. Please try again.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _pickingFromGallery = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to select photo from gallery. Please try again.'),
        ),
      );
    }
  }

  Future<void> _cropPhoto() async {
    final path = _photoPath;
    if (path == null || _cropping || _continuing) return;

    setState(() => _cropping = true);
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 88,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop meal photo',
            toolbarColor: const Color(0xFF141212),
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: orange,
            statusBarLight: false,
            backgroundColor: const Color(0xFF141212),
            lockAspectRatio: false,
            initAspectRatio: CropAspectRatioPreset.original,
          ),
          IOSUiSettings(
            title: 'Crop meal photo',
            aspectRatioLockEnabled: false,
          ),
        ],
      );

      if (!mounted) return;
      if (cropped != null && cropped.path.isNotEmpty) {
        await FoodRecognitionService.validateImageFile(cropped.path);
        if (!mounted) return;
        setState(() {
          _photoPath = cropped.path;
        });
      }
    } on FoodRecognitionException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not crop photo. You can still continue with the original.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _cropping = false);
    }
  }

  void _retakePhoto() {
    if (_continuing) return;

    if (_photoFromGallery) {
      _pickFromGallery();
      return;
    }

    setState(() {
      _photoPath = null;
    });
  }

  Future<void> _continueWithPhoto() async {
    final path = _photoPath;

    if (path == null || _continuing) {
      return;
    }

    try {
      await FoodRecognitionService.validateImageFile(path);
    } on FoodRecognitionException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      return;
    }

    if (!mounted) return;

    if (widget.onPhotoCaptured == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Food analysis screen is not connected.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _continuing = true;
    });

    widget.onPhotoCaptured!(path);

    if (mounted) {
      setState(() {
        _continuing = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Widget _cameraPreview() {
    final controller = _controller;

    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          color: orange,
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white70,
                size: 52,
              ),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _initializeCamera,
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Try again'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickingFromGallery ? null : _pickFromGallery,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Choose from gallery'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (controller == null ||
        !controller.value.isInitialized) {
      return const Center(
        child: Text(
          'Camera unavailable',
          style: TextStyle(
            color: Colors.white,
          ),
        ),
      );
    }

    return SizedBox.expand(
      child: CameraPreview(controller),
    );
  }

  Widget _scannerFrame() {
    return IgnorePointer(
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.82,
          heightFactor: 0.43,
          child: CustomPaint(
            painter: _ScannerFramePainter(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photoPath = _photoPath;

    return ColoredBox(
      color: const Color(0xFF141212),
      child: Stack(
        children: [
          Positioned.fill(
            child: photoPath == null
                ? _cameraPreview()
                : Image.file(
              File(photoPath),
              fit: BoxFit.cover,
              errorBuilder: (
                  context,
                  error,
                  stackTrace,
                  ) {
                return const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 50,
                  ),
                );
              },
            ),
          ),
          if (photoPath == null &&
              !_loading &&
              _error == null)
            Positioned.fill(
              child: _scannerFrame(),
            ),
          Positioned(
            left: 18,
            right: 18,
            top: 16,
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    onPressed: widget.onBack,
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      photoPath == null
                          ? 'Scan your meal'
                          : 'Review photo',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: photoPath == null
                        ? (!_loading ? _switchCamera : null)
                        : (!_cropping && !_continuing ? _cropPhoto : null),
                    tooltip: photoPath == null ? 'Switch camera' : 'Crop photo',
                    icon: Icon(
                      photoPath == null
                          ? Icons.cameraswitch_outlined
                          : Icons.crop_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (photoPath == null &&
              !_loading &&
              _error == null)
            const Positioned(
              left: 20,
              right: 20,
              bottom: 145,
              child: Text(
                'Position the full meal inside the frame',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 28,
            child: SafeArea(
              top: false,
              child: photoPath == null
                  ? Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceAround,
                children: [
                  IconButton(
                    onPressed: _pickingFromGallery || _capturing
                        ? null
                        : _pickFromGallery,
                    tooltip: 'Choose from gallery',
                    icon: const Icon(
                      Icons.photo_library_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  GestureDetector(
                    onTap: _capturing || _loading || _pickingFromGallery
                        ? null
                        : _capturePhoto,
                    child: Container(
                      width: 78,
                      height: 78,
                      padding:
                      const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 3,
                        ),
                      ),
                      child: Container(
                        decoration:
                        const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: _capturing
                            ? const Padding(
                          padding:
                          EdgeInsets.all(17),
                          child:
                          CircularProgressIndicator(
                            color: orange,
                            strokeWidth: 3,
                          ),
                        )
                            : null,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _capturing || _loading || _pickingFromGallery
                        ? null
                        : _capturePhoto,
                    tooltip: 'Take photo',
                    icon: const Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ],
              )
                  : Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _continuing
                          ? null
                          : _retakePhoto,
                      style:
                      OutlinedButton.styleFrom(
                        foregroundColor:
                        Colors.white,
                        side: const BorderSide(
                          color: Colors.white,
                        ),
                        minimumSize:
                        const Size(0, 50),
                      ),
                      child: Text(_photoFromGallery ? 'Replace' : 'Retake'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _continuing
                          ? null
                          : _continueWithPhoto,
                      style:
                      ElevatedButton.styleFrom(
                        backgroundColor: orange,
                        foregroundColor:
                        Colors.white,
                        minimumSize:
                        const Size(0, 50),
                      ),
                      child: _continuing
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child:
                        CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Text('Continue'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const double corner = 27;

    final path = Path()
      ..moveTo(corner, 0)
      ..lineTo(18, 0)
      ..quadraticBezierTo(0, 0, 0, 18)
      ..lineTo(0, corner)
      ..moveTo(size.width - corner, 0)
      ..lineTo(size.width - 18, 0)
      ..quadraticBezierTo(
        size.width,
        0,
        size.width,
        18,
      )
      ..lineTo(size.width, corner)
      ..moveTo(0, size.height - corner)
      ..lineTo(0, size.height - 18)
      ..quadraticBezierTo(
        0,
        size.height,
        18,
        size.height,
      )
      ..lineTo(corner, size.height)
      ..moveTo(
        size.width - corner,
        size.height,
      )
      ..lineTo(
        size.width - 18,
        size.height,
      )
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width,
        size.height - 18,
      )
      ..lineTo(
        size.width,
        size.height - corner,
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(
      covariant CustomPainter oldDelegate,
      ) {
    return false;
  }
}
