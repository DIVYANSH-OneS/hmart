/// Central configuration for Hmart Hostel Mart.
///
/// Provide cloud values at build/run time using `--dart-define`:
/// ```
/// flutter build apk --release \
///   --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=your-anon-key \
///   --dart-define=OWNER_WHATSAPP=919876543210 \
///   --dart-define=OWNER_PIN=2027
/// ```
class AppConfig {
  AppConfig._();

  static const String appName = 'Hmart';
  static const String appSubtitle = 'Hostel Mart • Blocks A–F';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Owner WhatsApp number in international format without '+' (e.g., 919876543210).
  static const String ownerWhatsAppNumber = String.fromEnvironment(
    'OWNER_WHATSAPP',
    defaultValue: '919999999999',
  );

  static const String defaultOwnerPin = String.fromEnvironment(
    'OWNER_PIN',
    defaultValue: '2027',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty &&
      supabaseAnonKey.trim().isNotEmpty &&
      !supabaseUrl.contains('YOUR_SUPABASE') &&
      !supabaseAnonKey.contains('YOUR_SUPABASE');

  static const double freeDeliveryThreshold = 99.0;
  static const double standardDeliveryFee = 10.0;

  static const List<String> hostelBlocks = [
    'Block A — Andhadhun Block',
    'Block B — Badtameez Block',
    'Block C — Chatori Block',
    'Block D — Dhakad Block',
    'Block E — Ek Number Block',
    'Block F — Faltu-Timepass Block',
  ];

  static double calculateDeliveryFee(double subtotal) {
    if (subtotal <= 0) return 0;
    return subtotal < freeDeliveryThreshold ? standardDeliveryFee : 0;
  }

  static String formatInr(num amount) {
    if (amount == amount.roundToDouble()) {
      return '₹${amount.toInt()}';
    }
    return '₹${amount.toStringAsFixed(2)}';
  }
}
