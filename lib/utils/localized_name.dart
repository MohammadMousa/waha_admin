import 'dart:convert';

/// The language names stored in both languages are shown in. Set by
/// `LocaleState`; kept here so plain helpers can read it without a context.
String uiLanguage = 'en';

/// Parses a name field that may be a raw JSON string or map like
/// `{"ar":"...","en":"..."}` (as returned by the inventory reports API for
/// `product_name` / `branch_display_name`), preferring [uiLanguage]. Falls back
/// to [fallback] (e.g. a plain `branch_name` column) if parsing fails or
/// yields nothing.
String parseLocalizedName(dynamic raw, {String fallback = '—'}) {
  if (raw != null) {
    try {
      final m = (raw is Map)
          ? Map<String, dynamic>.from(raw)
          : Map<String, dynamic>.from(jsonDecode(raw.toString()) as Map);
      // First non-empty value: a product named in one language only is saved
      // with the other one empty, which must not hide the name it has.
      final other = uiLanguage == 'ar' ? 'en' : 'ar';
      for (final v in [m[uiLanguage], m[other], ...m.values]) {
        final name = (v ?? '').toString().trim();
        if (name.isNotEmpty) return name;
      }
    } catch (_) {}
  }
  return fallback;
}
