import '../l10n/app_localizations.dart';

/// Humanized labels for backend role names (`SUPER_ADMIN`, `ORGANIZATION_OWNER`, …).
/// Keep the admin app's UI vocabulary in one place instead of re-deriving it per screen.
String roleDisplayName(AppLocalizations l, String? role) => switch (role) {
      null || '' => l.roleUser,
      'SUPER_ADMIN' => l.roleSuperAdmin,
      'ORGANIZATION_OWNER' => l.roleOrganizationOwner,
      'BRANCH_ADMIN' => l.roleBranchAdmin,
      'OPERATOR' => l.roleOperator,
      'CASHIER' => l.roleCashier,
      'KIOSK' => l.roleKiosk,
      _ => role,
    };
