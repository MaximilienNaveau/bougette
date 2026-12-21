// What only Android knows, asked through MainActivity.kt.

import 'package:flutter/services.dart';

const _channel = MethodChannel('bougette');

/// A folder of the app on Android: `filesDir`, private, for the database;
/// `exportDir`, readable when the phone is plugged into a computer.
Future<String> androidFolder(String which) async =>
    (await _channel.invokeMethod<String>(which))!;
