import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'app_controller.dart';
import 'screens/login_screen.dart';
import 'screens/patients/patient_form_screen.dart';
import 'screens/patients/patient_profile_screen.dart';
import 'screens/patients/patients_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/shell.dart';

GoRouter buildRouter(AppController app) {
  return GoRouter(
    initialLocation: '/patients',
    refreshListenable: app,
    redirect: (context, state) {
      final atLogin = state.matchedLocation == '/login';
      if (app.session == null) return atLogin ? null : '/login';
      return atLogin ? '/patients' : null;
    },
    routes: [
      _route('/login', (_) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [_route('/patients', (_) => const PatientsScreen())],
          ),
          StatefulShellBranch(
            routes: [_route('/settings', (_) => const SettingsScreen())],
          ),
        ],
      ),
      _route(
        '/patients/new',
        (state) =>
            PatientFormScreen(initialName: state.uri.queryParameters['name']),
      ),
      _route(
        '/patients/:id',
        (state) => PatientProfileScreen(patientId: state.pathParameters['id']!),
      ),
      _route(
        '/patients/:id/edit',
        (state) => PatientFormScreen(patientId: state.pathParameters['id']),
      ),
    ],
  );
}

GoRoute _route(String path, Widget Function(GoRouterState) build) =>
    GoRoute(path: path, builder: (_, state) => build(state));
