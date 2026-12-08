import '../l10n/app_localizations.dart';

/// An order status code (`PAID`, `PENDING`, …) in the screen's language.
/// Unknown codes are shown as they are.
String orderStatusLabel(AppLocalizations l, String status) =>
    switch (status.toUpperCase()) {
      'PAID' => l.orderPaid,
      'DONE' => l.orderDone,
      'CREATED' => l.orderCreated,
      'PENDING' => l.orderPending,
      'CANCELLED' => l.orderCancelled,
      _ => status,
    };
