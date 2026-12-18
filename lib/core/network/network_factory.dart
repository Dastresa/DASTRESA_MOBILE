import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Dio configured with a cookie jar for the cookie-based Gradio session.
class NetworkFactory {
  NetworkFactory._();

  static Future<Dio> ttsDio(String baseUrl) async {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25),
        followRedirects: true,
        maxRedirects: 5,
        headers: const {'Accept': 'application/json'},
      ),
    );

    if (!kIsWeb) {
      final directory = await getApplicationSupportDirectory();
      final cookieDir =
          Directory('${directory.path}${Platform.pathSeparator}cookies');
      if (!cookieDir.existsSync()) {
        await cookieDir.create(recursive: true);
      }
      final jar = PersistCookieJar(
        ignoreExpires: false,
        storage: FileStorage(cookieDir.path),
      );
      dio.interceptors.add(CookieManager(jar));
    }
    return dio;
  }

  static Dio plainDio(String baseUrl, {Duration? timeout}) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: timeout ?? const Duration(seconds: 45),
        headers: const {'Accept': 'application/json'},
      ),
    );
  }
}
