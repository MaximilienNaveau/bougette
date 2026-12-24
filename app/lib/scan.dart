// Scanning a QR code with the phone's camera: a device code or an
// invitation the other device shows (qr.dart). The camera gives frames;
// Rust reads the code in them (`decodeQr`). Android only: the camera
// plugin has no Linux part, and a laptop shows codes rather than scans.

import 'dart:io';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'src/rust/api/members.dart';

/// A text field that also offers, on Android, to scan its text.
Widget scanField(
  BuildContext context,
  TextEditingController controller,
  String label,
) {
  return TextField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: Platform.isAndroid
          ? IconButton(
              tooltip: context.words.scan,
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: () async {
                final text = await Navigator.of(context).push<String>(
                  MaterialPageRoute(builder: (_) => const ScanScreen()),
                );
                if (text != null) controller.text = text;
              },
            )
          : null,
    ),
  );
}

/// The camera, until it sees a QR code: closes with its text.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  CameraController? _camera;
  String? _error;
  // A frame is being read: the next ones are skipped meanwhile.
  var _reading = false;
  var _done = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      // The back camera, else whichever there is.
      final back = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final camera = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        // Frames whose first plane is the brightness: what Rust reads.
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      // Asks for the camera permission the first time.
      await camera.initialize();
      if (!mounted) {
        await camera.dispose();
        return;
      }
      setState(() => _camera = camera);
      await camera.startImageStream(_read);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  Future<void> _read(CameraImage image) async {
    if (_reading || _done) return;
    _reading = true;
    final luma = image.planes.first;
    final text = await decodeQr(
      width: image.width,
      height: image.height,
      stride: luma.bytesPerRow,
      luma: luma.bytes,
    );
    _reading = false;
    if (text != null && !_done && mounted) {
      _done = true;
      Navigator.of(context).pop(text);
    }
  }

  @override
  void dispose() {
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      appBar: AppBar(title: Text(context.words.scan)),
      body: Center(
        child: _error != null
            ? Padding(padding: const EdgeInsets.all(16), child: Text(_error!))
            : camera == null
            ? const CircularProgressIndicator()
            : CameraPreview(camera),
      ),
    );
  }
}
