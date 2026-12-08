import 'package:flutter/material.dart';

import '../l10n/l10n_ext.dart';
import '../router/routes.dart';
import '../state/auth_state.dart';

class NavPage {
  final String label;
  final IconData icon;
  final String route;
  const NavPage(this.label, this.icon, this.route);
}

class NavSection {
  final String title;
  final IconData icon;
  final List<NavPage> pages;
  const NavSection(this.title, this.icon, this.pages);
}

/// The menu as this person may see it. Empty sections are left out.
List<NavSection> buildNav(AuthState auth, AppLocalizations l) {
  final level = auth.apiLevel;
  final system = level >= 3 && auth.hasPermission('MANAGE_SYSTEM');
  // The groups, their names and their order are the ones the admin always had.
  final sections = [
    NavSection(l.navDashboard, Icons.dashboard_outlined, [
      if (auth.canViewReports)
        NavPage(l.navDashboard, Icons.dashboard_outlined, Routes.dashboard),
    ]),
    NavSection(l.navReporting, Icons.bar_chart_outlined, [
      if (auth.hasPermission('VIEW_ALL_ORDERS'))
        NavPage(l.navOrders, Icons.receipt_long_outlined, Routes.orders),
      if (level >= 3 && auth.hasPermission('VIEW_COUPONS'))
        NavPage(l.navCouponSales, Icons.confirmation_number_outlined, Routes.couponReport),
      if (auth.canViewReports) ...[
        NavPage(l.navProductsSales, Icons.shopping_bag_outlined, Routes.productsSales),
        NavPage(l.navCharts, Icons.insert_chart_outlined, Routes.charts),
      ],
    ]),
    NavSection(l.navInventory, Icons.warehouse_outlined, [
      if (auth.canViewInventoryReports) ...[
        NavPage(l.navStock, Icons.inventory_2_outlined, Routes.inventoryStock),
        NavPage(l.navTransfers, Icons.north_east_outlined, Routes.inventoryTransfers),
        NavPage(l.navReturns, Icons.south_west_outlined, Routes.inventoryReturns),
        NavPage(l.navVisits, Icons.badge_outlined, Routes.inventoryVisits),
      ],
      if (auth.canViewWastes)
        NavPage(l.navWastes, Icons.delete_sweep_outlined, Routes.inventoryWastes),
    ]),
    NavSection(l.navCatalog, Icons.category_outlined, [
      if (auth.hasPermission('VIEW_PRODUCTS')) ...[
        NavPage(l.navProducts, Icons.grid_view_outlined, Routes.products),
        NavPage(l.navMissingProducts, Icons.search_off_outlined, Routes.missingProducts),
      ],
      NavPage(l.navCategories, Icons.category_outlined, Routes.categories),
    ]),
    NavSection(l.navMarketing, Icons.campaign_outlined, [
      if (auth.hasPermission('EDIT_RESOURCES')) ...[
        NavPage(l.navAdvertisements, Icons.burst_mode_outlined, Routes.advertisements),
        NavPage(l.navPages, Icons.web_outlined, Routes.landingPages),
      ],
      // Offers exist from backend api level 2, coupons from level 3.
      if (level >= 2 && auth.hasPermission('VIEW_OFFERS'))
        NavPage(l.navOffers, Icons.local_offer_outlined, Routes.offers),
      if (level >= 3 && auth.hasPermission('VIEW_COUPONS'))
        NavPage(l.navCoupons, Icons.confirmation_number_outlined, Routes.coupons),
    ]),
    NavSection(l.navAdministration, Icons.admin_panel_settings_outlined, [
      if (auth.canManageSettings)
        NavPage(l.navOrganizationSettings, Icons.tune, Routes.organizationProperties),
      if (level >= 7 && auth.canManageSettings)
        NavPage(l.navDeviceSync, Icons.sync_alt, Routes.deviceSync),
      if (auth.hasPermission('MANAGE_STORES'))
        NavPage(l.navStores, Icons.store_outlined, Routes.stores),
      // Accounts (users table) is for super admins; employees for branch admins too.
      if (auth.hasPermission('MANAGE_USERS'))
        NavPage(l.navAccounts, Icons.people_outline, Routes.accounts),
      if (auth.hasPermission('MANAGE_EMPLOYEES'))
        NavPage(l.navEmployees, Icons.badge_outlined, Routes.employees),
      if (auth.hasPermission('MANAGE_ROLES'))
        NavPage(l.navRoles, Icons.admin_panel_settings_outlined, Routes.roles),
      if (auth.canManagePaymentMethods)
        NavPage(l.navPaymentMethods, Icons.payment_outlined, Routes.paymentMethodsGlobal),
      if (auth.canManageSettings)
        NavPage(l.navReceiptInfo, Icons.receipt_outlined, Routes.receiptInfoGlobal),
      if (auth.hasPermission('EDIT_RESOURCES'))
        NavPage(l.navFilesManager, Icons.folder_outlined, Routes.resourceExplorerGlobal),
    ]),
    NavSection(l.navDevicesManagement, Icons.devices_other_outlined, [
      if (auth.hasPermission('MANAGE_DEVICES')) ...[
        NavPage(l.navDevices, Icons.devices_outlined, Routes.devices),
        NavPage(l.navDeviceLogs, Icons.receipt_long_outlined, Routes.deviceLogs),
        NavPage(l.navDeviceStatus, Icons.wifi_tethering_outlined, Routes.deviceStatus),
      ],
    ]),
    NavSection(l.navIntegrations, Icons.extension_outlined, [
      if (auth.canManageIntegrations) ...[
        NavPage(l.navOdoo, Icons.hub_outlined, Routes.odooAdmin),
        NavPage(l.navSyncLogs, Icons.sync_outlined, Routes.integrationLogs),
      ],
    ]),
    NavSection(l.navSystem, Icons.settings_outlined, [
      // The organization list is only worth a screen when there is a choice.
      if (system && auth.organizations.length > 1)
        NavPage(l.navOrganizations, Icons.apartment_outlined, Routes.organizations),
      if (system)
        NavPage(l.navSystemConfiguration, Icons.settings_applications_outlined,
            Routes.systemConfig),
    ]),
    NavSection(l.navAudit, Icons.history_outlined, [
      if (auth.canViewAudit)
        NavPage(l.navAudit, Icons.history_outlined, Routes.systemAudit),
    ]),
  ];
  return [for (final s in sections) if (s.pages.isNotEmpty) s];
}

/// The menu label of [route], or null for a screen that is not in the menu.
String? navLabel(AuthState auth, AppLocalizations l, String route) {
  for (final s in buildNav(auth, l)) {
    for (final p in s.pages) {
      if (p.route == route) return p.label;
    }
  }
  return route == Routes.profile ? l.navProfile : null;
}
