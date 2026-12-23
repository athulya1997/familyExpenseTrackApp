import 'dart:math';

class InviteCodeGenerator {
  InviteCodeGenerator._();

  static const _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String generate() {
    final rng = Random.secure();
    final code = List.generate(
      6,
      (_) => _chars[rng.nextInt(_chars.length)],
    ).join();
    return 'FAM-$code';
  }
}
