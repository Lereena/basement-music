import 'dart:io';

import 'package:basement_music/app.dart';
import 'package:basement_music/app_config.dart';
import 'package:flutter/foundation.dart';

const _devHost = String.fromEnvironment('DEV_HOST', defaultValue: '10.0.2.2');
const _androidEmulatorBackend = 'http://$_devHost:9000';
const _localhost = 'http://localhost:9000';
// Shared links on mobile point at the production web app so App Links /
// Universal Links (verified for that domain) open the installed app.
const _webUrl = String.fromEnvironment('WEB_URL', defaultValue: 'https://basement.madetara.dev');

void main() {
  String baseUrl = _localhost;

  if (!kIsWeb && Platform.isAndroid) {
    baseUrl = _androidEmulatorBackend;
  }

  final config = AppConfig(baseUrl: baseUrl, webUrl: _webUrl);

  runBasement(config);
}
