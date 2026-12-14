import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

Dio createApiClient(String baseUrl) {
  final uri = Uri.tryParse(baseUrl);
  // CR-06: у release-збірці дозволено лише HTTPS (OWASP MASVS-NETWORK).
  const allowedSchemes = kReleaseMode ? ['https'] : ['http', 'https'];
  if (uri == null ||
      !allowedSchemes.contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/')) {
    throw ArgumentError(
      kReleaseMode
          ? 'API_BASE_URL must be an HTTPS origin.'
          : 'API_BASE_URL must be an HTTP(S) origin.',
    );
  }
  return Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    sendTimeout: const Duration(seconds: 10),
    headers: {'Accept': 'application/json'},
  ));
}
