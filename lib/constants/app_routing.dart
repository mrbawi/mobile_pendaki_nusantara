import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/island_collection.dart';
import '../models/mountain.dart';
import '../providers/auth_provider.dart';
import '../screens/collection_form_screen.dart';
import '../screens/collections_screen.dart';
import '../screens/account_form_screens.dart';
import '../screens/explore_screen.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/mountain_detail_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/register_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/wishlists_screen.dart';
import '../widgets/floating_bottom_nav.dart';

/// Route yang memerlukan login — dialihkan ke /login jika belum auth.
const _protectedPaths = {
  '/collections',
  '/wishlists',
  '/profile',
  '/settings',
};

GoRouter buildRouter(AuthProvider auth) => GoRouter(
      initialLocation: '/splash',
      refreshListenable: auth,
      redirect: (context, state) {
        final loggedIn = auth.isLoggedIn;
        final initializing = auth.initializing;
        final location = state.matchedLocation;

        // Saat masih loading awal → tetap di splash
        if (initializing) {
          return location == '/splash' ? null : '/splash';
        }

        // Sudah login → cegah akses splash / login / register
        if (loggedIn &&
            (location == '/splash' ||
                location == '/login' ||
                location == '/register')) {
          return '/home';
        }

        // Belum login → redirect HANYA jika path terproteksi.
        // (/splash sengaja dibiarkan lolos supaya landing page bisa tampil
        //  dan user bebas pindah ke /login atau /register.)
        final isProtected = _protectedPaths
            .any((p) => location == p || location.startsWith('$p/'));
        if (!loggedIn && isProtected) return '/login';

        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          builder: (_, __) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (_, __) => const RegisterScreen(),
        ),
        // Layar mandiri (di luar bottom nav)
        GoRoute(
          path: '/settings',
          builder: (_, __) => const SettingsScreen(),
          routes: [
            GoRoute(
              path: 'edit-profile',
              builder: (_, __) => const EditProfileScreen(),
            ),
            GoRoute(
              path: 'password',
              builder: (_, __) => const ChangePasswordScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (_, __) => const ForgotPasswordScreen(),
        ),
        // Shell dengan 5 tab bottom nav
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => Scaffold(
            body: navigationShell,
            bottomNavigationBar:
                FloatingBottomNav(navigationShell: navigationShell),
          ),
          branches: [
            // 0 — Beranda
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (_, __) => const HomeScreen(),
                ),
              ],
            ),
            // 1 — Jelajah
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/explore',
                  builder: (_, __) => const ExploreScreen(),
                  routes: [
                    GoRoute(
                      path: ':id',
                      builder: (context, state) {
                        final id =
                            int.tryParse(state.pathParameters['id'] ?? '') ??
                                0;
                        final mountain = state.extra as Mountain?;
                        return MountainDetailScreen(id: id, mountain: mountain);
                      },
                    ),
                  ],
                ),
              ],
            ),
            // 2 — Koleksi (terproteksi)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/collections',
                  builder: (_, __) => const CollectionsScreen(),
                  routes: [
                    GoRoute(
                      path: 'form',
                      builder: (context, state) {
                        final existing = state.extra as IslandCollection?;
                        return CollectionFormScreen(existing: existing);
                      },
                    ),
                  ],
                ),
              ],
            ),
            // 3 — Wishlist (terproteksi)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/wishlists',
                  builder: (_, __) => const WishlistsScreen(),
                ),
              ],
            ),
            // 4 — Profil (terproteksi)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (_, __) => const ProfileScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
