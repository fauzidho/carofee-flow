class DateHelper {
  /// Robust parsing of a date string that can handle various formats:
  /// - YYYY-MM-DD (standard ISO)
  /// - DD-MM-YYYY or any 3 parts separated by '-' or '/'
  /// - Full ISO strings with time components
  /// - Safely trims whitespace and handles empty/null strings
  static DateTime? parseDate(String? dateStr) {
    if (dateStr == null) return null;
    final trimmed = dateStr.trim();
    if (trimmed.isEmpty) return null;

    // Try standard DateTime parsing (ISO 8601 formats)
    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) return parsed;

    // Custom split-based parsing for non-standard formats
    try {
      final cleaned = trimmed.replaceAll('/', '-');
      final parts = cleaned.split('-');
      if (parts.length == 3) {
        final p0 = int.tryParse(parts[0].trim());
        final p1 = int.tryParse(parts[1].trim());
        final p2 = int.tryParse(parts[2].trim());
        
        if (p0 != null && p1 != null && p2 != null) {
          // Check if the year is the first or the third component
          if (p0 > 1000) {
            // YYYY-MM-DD
            return DateTime(p0, p1, p2);
          } else if (p2 > 1000) {
            // DD-MM-YYYY
            return DateTime(p2, p1, p0);
          } else {
            // Fallback
            return DateTime(p0, p1, p2);
          }
        }
      }
    } catch (_) {
      // Return null on any error instead of crashing
    }

    return null;
  }

  /// Calculates days left until the expired date relative to today (ignoring time components)
  static int getDaysLeft(String? expiredDateStr) {
    final expDate = parseDate(expiredDateStr);
    if (expDate == null) return 99; // Fallback days left

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final expCompareDate = DateTime(expDate.year, expDate.month, expDate.day);
    
    return expCompareDate.difference(todayDate).inDays;
  }
}
