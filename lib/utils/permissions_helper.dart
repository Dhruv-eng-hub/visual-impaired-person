import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/tts_service.dart';

class PermissionsHelper {
  static final TtsService _tts = TtsService();

  /// Checks and requests both camera and microphone permissions with spoken guidance
  static Future<bool> ensureRequiredPermissions() async {
    final micGranted = await checkAndRequestMicrophone();
    final cameraGranted = await checkAndRequestCamera();
    return micGranted && cameraGranted;
  }

  static Future<bool> checkAndRequestMicrophone() async {
    var status = await Permission.microphone.status;
    if (status.isGranted) return true;

    if (status.isDenied) {
      await _tts.speak('Microphone permission is required for voice commands. Requesting access now.');
      status = await Permission.microphone.request();
      if (status.isGranted) {
        await _tts.speak('Microphone access granted.');
        return true;
      }
    }

    if (status.isPermanentlyDenied) {
      await _tts.speak(
        'Microphone permission is permanently disabled. Please enable microphone permission in device settings to use voice controls.',
      );
      await openAppSettings();
      return false;
    }

    return status.isGranted;
  }

  static Future<bool> checkAndRequestCamera() async {
    var status = await Permission.camera.status;
    if (status.isGranted) return true;

    if (status.isDenied) {
      await _tts.speak('Camera permission is required to read text and identify objects. Requesting access now.');
      status = await Permission.camera.request();
      if (status.isGranted) {
        await _tts.speak('Camera access granted.');
        return true;
      }
    }

    if (status.isPermanentlyDenied) {
      await _tts.speak(
        'Camera permission is permanently disabled. Please enable camera permission in device settings to scan your surroundings.',
      );
      await openAppSettings();
      return false;
    }

    return status.isGranted;
  }
}

