import 'package:go_router/go_router.dart';
import '../screens/home_screen.dart';
import '../screens/campanha_form_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/compradores_screen.dart';
import '../screens/venda_form_screen.dart';
import '../screens/export_screen.dart';
import '../screens/vendedor_detail_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/campanha/nova',
      builder: (context, state) => const CampanhaFormScreen(),
    ),
    GoRoute(
      path: '/campanha/:id',
      builder: (context, state) {
        final idStr = state.pathParameters['id']!;
        final id = int.parse(idStr);
        return DashboardScreen(campanhaId: id);
      },
    ),
    GoRoute(
      path: '/campanha/:id/compradores',
      builder: (context, state) {
        final idStr = state.pathParameters['id']!;
        final id = int.parse(idStr);
        return CompradoresScreen(campanhaId: id);
      },
    ),
    GoRoute(
      path: '/campanha/:id/vender',
      builder: (context, state) {
        final idStr = state.pathParameters['id']!;
        final id = int.parse(idStr);
        final vendaIdStr = state.uri.queryParameters['vendaId'];
        final vendaId = vendaIdStr != null ? int.tryParse(vendaIdStr) : null;
        return VendaFormScreen(campanhaId: id, vendaId: vendaId);
      },
    ),
    GoRoute(
      path: '/campanha/:id/exportar',
      builder: (context, state) {
        final idStr = state.pathParameters['id']!;
        final id = int.parse(idStr);
        return ExportScreen(campanhaId: id);
      },
    ),
    GoRoute(
      path: '/campanha/:id/vendedor/:vendaId',
      builder: (context, state) {
        final campanhaId = int.parse(state.pathParameters['id']!);
        final vendaId = int.parse(state.pathParameters['vendaId']!);
        return VendedorDetailScreen(
          campanhaId: campanhaId,
          vendaId: vendaId,
        );
      },
    ),
  ],
);
