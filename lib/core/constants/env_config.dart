import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:medi_connect/core/services/app_logger.dart';

class EnvConfig {
  static String _apiKey = 'sb_publishable_AHQA5xSNUg0vwHTGbdskHA_n6MD9Qdz';
  static String _apiUrl = 'https://ldxsdyvmfayxuaczmtuu.supabase.co';
  static String _storageUrl =
      'https://ldxsdyvmfayxuaczmtuu.storage.supabase.co/storage/v1/s3';
  static String _storageBucket = 'medi_connect_store';
  // Single Doctor mode configuration
  static bool _isSingleDoctor = false;
  static String _singleDoctorId = '';

  static final String _sentryDsn =
      'https://82ef6c388c737bf706ad27b2681400df@o4511729566810112.ingest.de.sentry.io/4511729574215760';
  static String get apiKey => _apiKey;
  static String get apiUrl => _apiUrl;
  static String get storageUrl => _storageUrl;
  static String get storageBucket => _storageBucket;
  static bool get isSingleDoctor => _isSingleDoctor;
  static String get singleDoctorId => _singleDoctorId;

  /// Loads configuration values from secure storage overrides, if present.
  /// Otherwise caches the compiled-in defaults so they can be inspected later.
  static Future<void> initialize() async {
    const secureStorage = FlutterSecureStorage(
      aOptions: AndroidOptions(),
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
      mOptions: MacOsOptions(usesDataProtectionKeychain: false),
    );

    try {
      final cachedKey = await secureStorage.read(key: 'SUPABASE_API_KEY');
      if (cachedKey != null && cachedKey.isNotEmpty) {
        _apiKey = cachedKey;
        _apiUrl = await secureStorage.read(key: 'SUPABASE_API_URL') ?? _apiUrl;
        _storageUrl =
            await secureStorage.read(key: 'SUPABASE_STORAGE_URL') ??
            _storageUrl;
        _storageBucket =
            await secureStorage.read(key: 'SUPABASE_STORAGE_BUCKET') ??
            _storageBucket;
        // Load single doctor mode config
        final modeStr = await secureStorage.read(key: 'SINGLE_DOCTOR_MODE');
        _isSingleDoctor = (modeStr?.toLowerCase() == 'true');
        _singleDoctorId =
            await secureStorage.read(key: 'SINGLE_DOCTOR_ID') ?? '';
      } else {
        // Cache the compiled-in defaults so overrides can be edited in place.
        await secureStorage.write(key: 'SUPABASE_API_KEY', value: _apiKey);
        await secureStorage.write(key: 'SUPABASE_API_URL', value: _apiUrl);
        await secureStorage.write(
          key: 'SUPABASE_STORAGE_URL',
          value: _storageUrl,
        );
        await secureStorage.write(
          key: 'SUPABASE_STORAGE_BUCKET',
          value: _storageBucket,
        );
        await secureStorage.write(
          key: 'SINGLE_DOCTOR_MODE',
          value: _isSingleDoctor.toString(),
        );
        await secureStorage.write(
          key: 'SINGLE_DOCTOR_ID',
          value: _singleDoctorId,
        );
      }
    } catch (e) {
      AppLogger.warning('Secure storage unavailable, using defaults: $e');
    }
  }

  EnvConfig._();

  static String get sentryDsn => _sentryDsn;
}
