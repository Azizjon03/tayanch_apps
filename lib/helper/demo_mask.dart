/// Demo mode masking for sensitive identifiers.
///
/// Replaces real company names and contract numbers with deterministic
/// placeholders modeled on Uzbek banks and financial institutions, so the
/// same real value always renders as the same fake value across screens.
/// Real values remain untouched in the database and API layer — masking
/// happens at the display site only. The bank names used here are public
/// brands chosen for demo realism only; they do not represent actual
/// clients or debtors.
class DemoMask {
  static const List<String> _companyPool = [
    'Hamkorbank',
    'Kapitalbank',
    'Ipoteka-Bank',
    'Asaka Bank',
    'NBU',
    'Anorbank',
    'TBC Bank Uzbekistan',
    'Davr Bank',
    'Trustbank',
    'Aloqabank',
    'Agrobank',
    'Mikrokreditbank',
    'Sanoatqurilishbank',
    'Orient Finans Bank',
    'Universal Bank',
    'Asia Alliance Bank',
    'InFinBank',
    'Turkiston Bank',
    'Garant Bank',
    'Ravnaq Bank',
    'Madad Invest Bank',
    'Ziraat Bank',
    'Hayot Bank',
    'Smart Bank',
  ];

  static const List<String> _contractPrefixPool = [
    'HMK', 'KPB', 'IPB', 'ASK', 'NBU', 'ANR', 'TBC', 'DVR',
    'TRB', 'ALQ', 'AGR', 'MKB', 'SQB', 'OFB', 'UNB', 'AAB',
    'IFB', 'TKB', 'GRB', 'RVB', 'MIB', 'ZRB', 'HYB', 'SMB',
  ];

  static String company(Object? real) {
    final input = real?.toString().trim() ?? '';
    if (input.isEmpty) return '';
    final idx = input.hashCode.abs() % _companyPool.length;
    return _companyPool[idx];
  }

  static String contract(Object? real) {
    final input = real?.toString().trim() ?? '';
    if (input.isEmpty) return '';
    final hash = input.hashCode.abs();
    final prefix = _contractPrefixPool[hash % _contractPrefixPool.length];
    final digits = hash.toString().padLeft(8, '0');
    return '$prefix-${digits.substring(digits.length - 8)}';
  }

  // Partial masks: keep ~30% of the original characters visible so the value
  // is still recognizable, but the rest is hidden behind `•`. Real values stay
  // untouched in storage/network — masking happens at the display site only.

  static const String _dot = '•';

  static String name(Object? real) {
    final input = real?.toString().trim() ?? '';
    if (input.isEmpty) return '';
    final parts = input.split(RegExp(r'\s+'));
    return parts
        .map((p) => p.isEmpty ? p : '${p[0]}${_dot * (p.length - 1)}')
        .join(' ');
  }

  static String pinfl(Object? real) {
    final input = real?.toString().trim() ?? '';
    if (input.isEmpty) return '';
    if (input.length <= 4) return input;
    return '${_dot * (input.length - 4)}${input.substring(input.length - 4)}';
  }

  static String passport(Object? real) {
    final input = real?.toString().trim() ?? '';
    if (input.isEmpty) return '';
    final compact = input.replaceAll(RegExp(r'\s+'), '');
    if (compact.length <= 4) return compact;
    return '${_dot * (compact.length - 4)}${compact.substring(compact.length - 4)}';
  }

  static String phone(Object? real) {
    final input = real?.toString().trim() ?? '';
    if (input.isEmpty) return '';
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 8) return '+$digits';
    final head = digits.substring(0, 5);
    final tail = digits.substring(digits.length - 3);
    return '+$head****$tail';
  }

  static String imageUrl(Object? real) {
    final input = real?.toString().trim() ?? '';
    if (input.isEmpty) return '';
    final seed = input.hashCode.abs();
    return 'https://picsum.photos/seed/$seed/800/800';
  }
}
