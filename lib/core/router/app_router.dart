import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/bloc/auth/auth_bloc.dart';
import '../../presentation/pages/auth/login_page.dart';
import '../../presentation/pages/dashboard/dashboard_page.dart';
import '../../presentation/pages/settings/settings_page.dart';
import '../../presentation/pages/transactions/transactions_page.dart';

/// GoRouter configuration with deep link support.
///
/// [Interview note — Deep Linking]:
/// This router handles both custom scheme (`myapp://`) and universal links
/// (`https://demo-fintech.app/`). The `redirect` function implements the
/// "queue deep link → auth → resume" pattern:
///
/// 1. User taps a deep link while logged out.
/// 2. GoRouter's redirect sees the user is unauthenticated.
/// 3. It saves the intended destination and redirects to /login.
/// 4. After auth succeeds, the redirect checks again and allows navigation.
///
/// The actual intent-filter and associated domains config live in:
/// - Android: AndroidManifest.xml
/// - iOS: Info.plist + Runner.entitlements
class AppRouter {
  final AuthBloc authBloc;

  /// Pending deep link path — set when a deep link arrives while logged out.
  String? _pendingDeepLink;

  AppRouter({required this.authBloc});

  late final GoRouter router = GoRouter(
    initialLocation: '/login',
    debugLogDiagnostics: true,
    redirect: _guardRoute,
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      // ─── Main app shell ────────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => _AppShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            name: 'dashboard',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/transactions',
            name: 'transactions',
            builder: (context, state) => const TransactionsPage(),
          ),
          GoRoute(
            path: '/transaction/:id',
            name: 'transactionDetail',
            builder: (context, state) {
              final id = state.pathParameters['id'] ?? '';
              // For now, show a placeholder detail page
              return _TransactionDetailPlaceholder(id: id);
            },
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
    ],
  );

  /// Route guard: redirects unauthenticated users to login.
  ///
  /// [Interview note — Deep Link While Logged Out]:
  /// If a deep link arrives (e.g., myapp://transaction/abc123) while
  /// the user is not authenticated:
  /// 1. Save the path in _pendingDeepLink.
  /// 2. Redirect to /login.
  /// 3. After successful auth, the redirect function checks for a pending
  ///    deep link and navigates there instead of the default /dashboard.
  String? _guardRoute(BuildContext context, GoRouterState state) {
    final isAuthenticated = authBloc.state is AuthAuthenticated;
    final isLoginRoute = state.matchedLocation == '/login';

    if (!isAuthenticated) {
      if (!isLoginRoute) {
        // Save the deep link for after auth
        _pendingDeepLink = state.matchedLocation;
      }
      return isLoginRoute ? null : '/login';
    }

    // User is authenticated
    if (isLoginRoute) {
      // Resume pending deep link or go to dashboard
      final destination = _pendingDeepLink ?? '/dashboard';
      _pendingDeepLink = null;
      return destination;
    }

    return null; // No redirect needed
  }
}

/// App shell with bottom navigation.
class _AppShell extends StatefulWidget {
  final Widget child;
  const _AppShell({required this.child});

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          switch (index) {
            case 0:
              context.go('/dashboard');
              break;
            case 1:
              context.go('/transactions');
              break;
            case 2:
              context.go('/settings');
              break;
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

/// Placeholder for transaction detail page.
class _TransactionDetailPlaceholder extends StatelessWidget {
  final String id;
  const _TransactionDetailPlaceholder({required this.id});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Transaction $id')),
      body: Center(
        child: Text('Transaction detail for $id'),
      ),
    );
  }
}
