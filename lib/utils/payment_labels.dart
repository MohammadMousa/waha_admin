import '../l10n/app_localizations.dart';

/// A payment method or type code in the screen's language; provider names are
/// written as the companies write them. Unknown codes are shown as they are.
String paymentLabel(AppLocalizations l, String code) => switch (code.toUpperCase()) {
      'REDIRECT' => l.payRedirect,
      'QR_LINK' => l.payQrLink,
      'TERMINAL' => l.payTerminal,
      'PAYMENT_URL' => l.payUrl,
      'SIMULATED' => l.paySimulated,
      'STRIPE' => 'Stripe',
      'MYFATOORAH' => 'MyFatoorah',
      _ => code,
    };
