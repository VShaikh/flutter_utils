import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_utils/utils/log_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

void toast(level, icon, message, {type = ToastificationType.success}) {
  addDebug(message);
  // if (isAndroid() || kIsWeb) {
  toastification.show(
    description: RichText(
      text: TextSpan(
        text: message,
        style: const TextStyle(color: Colors.black87),
      ),
    ),
    title: Text(level),
    type: type,
    style: ToastificationStyle.flatColored,
    autoCloseDuration: const Duration(seconds: 1),
    alignment: Alignment.bottomCenter,
    animationDuration: const Duration(milliseconds: 200),
    icon: Icon(icon),
    showIcon: true,
    pauseOnHover: false,
    dragToClose: true,
    backgroundColor: Colors.black38,
    // applyBlurEffect: true,
  );
  // }
}

void toastInfo(message) {
  toast('Information', Icons.info, message, type: ToastificationType.success);
}

void toastWarn(message) {
  toast('Warning', Icons.warning, message, type: ToastificationType.warning);
}

void toastError(message) {
  toast('Error', Icons.error, message, type: ToastificationType.error);
}

void configureFlutterErrorHandling() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.red.withValues(alpha: 0.5),
        title: const Text('An error occurred'),
      ),
      body: Center(child: Text(details.toString())),
    );
  };
}

bool isAndroid() {
  if (kIsWeb) {
    return false;
  } else {
    return Platform.isAndroid;
  }
}

bool isLinux() {
  if (kIsWeb) {
    return false;
  } else {
    return Platform.isLinux;
  }
}

double? calculateContainerWidth(BuildContext context) {
  final size = MediaQuery.of(context).size;
  if (size.shortestSide <= 600) {
    return null;
  }
  final diff = (size.width - 600) / 100;
  final divisor = diff < 3 ? diff : 3;
  return size.width / divisor;
}
