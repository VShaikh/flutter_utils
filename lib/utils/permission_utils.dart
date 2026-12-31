import 'package:flutter_utils/utils/log_utils.dart';
import 'package:permission_handler/permission_handler.dart';

Future<bool> requestStoragePermission() async {
  final granted = await Permission.storage.request().isGranted;
  addDebug(granted ? 'Storage permission granted' : 'Storage permission denied');
  return granted;
}
