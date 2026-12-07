import 'package:flutter/material.dart';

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
List<NavSection> buildNav(AuthState auth) {
  final level = auth.apiLevel;
  final system = level >= 3 && auth.hasPermission('MANAGE_SYSTEM');
  // The groups, their names and their order are the ones the admin always had.
  final sections = [
    NavSection('Dashboard', Icons.dashboard_outlined, [
      if (auth.canViewReports)
        const NavPage('Dashboard', Icons.dashboard_outlined, Routes.dashboard),
    ]),
    NavSection('Reporting', Icons.bar_chart_outlined, [
      if (auth.hasPermission('VIEW_ALL_ORDERS'))
        const NavPage('Orders', Icons.receipt_long_outlined, Routes.orders),
      if (level >= 3 && auth.hasPermission('VIEW_COUPONS'))
        const NavPage('Coupon Sales', Icons.confirmation_number_outlined, Routes.couponReport),
      if (auth.canViewReports) ...const [
        NavPage('Products Sales', Icons.shopping_bag_outlined, Routes.productsSales),
        NavPage('Charts', Icons.insert_chart_outlined, Routes.charts),
      ],
    ]),
    NavSection('Inventory', Icons.warehouse_outlined, [
      if (auth.canViewInventoryReports) ...const [
        NavPage('Stock', Icons.inventory_2_outlined, Routes.inventoryStock),
        NavPage('Transfers', Icons.north_east_outlined, Routes.inventoryTransfers),
        NavPage('Returns', Icons.south_west_outlined, Routes.inventoryReturns),
        NavPage('Visits', Icons.badge_outlined, Routes.inventoryVisits),
      ],
      if (auth.canViewWastes)
        const NavPage('Wastes', Icons.delete_sweep_outlined, Routes.inventoryWastes),
    ]),
    NavSection('Catalog', Icons.category_outlined, [
      if (auth.hasPermission('VIEW_PRODUCTS')) ...const [
        NavPage('Products', Icons.grid_view_outlined, Routes.products),
        NavPage('Missing Products', Icons.search_off_outlined, Routes.missingProducts),
      ],
      const NavPage('Categories', Icons.category_outlined, Routes.categories),
    ]),
    NavSection('Marketing', Icons.campaign_outlined, [
      if (auth.hasPermission('EDIT_RESOURCES')) ...const [
        NavPage('Advertisements', Icons.burst_mode_outlined, Routes.advertisements),
        NavPage('Pages', Icons.web_outlined, Routes.landingPages),
      ],
      // Offers exist from backend api level 2, coupons from level 3.
      if (level >= 2 && auth.hasPermission('VIEW_OFFERS'))
        const NavPage('Offers', Icons.local_offer_outlined, Routes.offers),
      if (level >= 3 && auth.hasPermission('VIEW_COUPONS'))
        const NavPage('Coupons', Icons.confirmation_number_outlined, Routes.coupons),
    ]),
    NavSection('Administration', Icons.admin_panel_settings_outlined, [
      if (auth.canManageSettings)
        const NavPage('Organization Settings', Icons.tune, Routes.organizationProperties),
      if (level >= 7 && auth.canManageSettings)
        const NavPage('Device Sync', Icons.sync_alt, Routes.deviceSync),
      if (auth.hasPermission('MANAGE_STORES'))
        const NavPage('Stores', Icons.store_outlined, Routes.stores),
      // Accounts (users table) is for super admins; employees for branch admins too.
      if (auth.hasPermission('MANAGE_USERS'))
        const NavPage('Accounts', Icons.people_outline, Routes.accounts),
      if (auth.hasPermission('MANAGE_EMPLOYEES'))
        const NavPage('Employees', Icons.badge_outlined, Routes.employees),
      if (auth.hasPermission('MANAGE_ROLES'))
        const NavPage('Roles', Icons.admin_panel_settings_outlined, Routes.roles),
      if (auth.canManagePaymentMethods)
        const NavPage('Payment Methods', Icons.payment_outlined, Routes.paymentMethodsGlobal),
      if (auth.canManageSettings)
        const NavPage('Receipt Info', Icons.receipt_outlined, Routes.receiptInfoGlobal),
      if (auth.hasPermission('EDIT_RESOURCES'))
        const NavPage('Files Manager', Icons.folder_outlined, Routes.resourceExplorerGlobal),
    ]),
    NavSection('Devices Management', Icons.devices_other_outlined, [
      if (auth.hasPermission('MANAGE_DEVICES')) ...const [
        NavPage('Devices', Icons.devices_outlined, Routes.devices),
        NavPage('Device Logs', Icons.receipt_long_outlined, Routes.deviceLogs),
        NavPage('Device Status', Icons.wifi_tethering_outlined, Routes.deviceStatus),
      ],
    ]),
    NavSection('Integrations', Icons.extension_outlined, [
      if (auth.canManageIntegrations) ...const [
        NavPage('Odoo', Icons.hub_outlined, Routes.odooAdmin),
        NavPage('Sync Logs', Icons.sync_outlined, Routes.integrationLogs),
      ],
    ]),
    NavSection('System', Icons.settings_outlined, [
      // The organization list is only worth a screen when there is a choice.
      if (system && auth.organizations.length > 1)
        const NavPage('Organizations', Icons.apartment_outlined, Routes.organizations),
      if (system)
        const NavPage('System Configuration', Icons.settings_applications_outlined,
            Routes.systemConfig),
    ]),
    NavSection('Audit', Icons.history_outlined, [
      if (auth.canViewAudit)
        const NavPage('Audit', Icons.history_outlined, Routes.systemAudit),
    ]),
  ];
  return [for (final s in sections) if (s.pages.isNotEmpty) s];
}

/// The menu label of [route], or null for a screen that is not in the menu.
String? navLabel(AuthState auth, String route) {
  for (final s in buildNav(auth)) {
    for (final p in s.pages) {
      if (p.route == route) return p.label;
    }
  }
  return route == Routes.profile ? 'Profile' : null;
}
