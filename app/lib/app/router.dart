import 'package:go_router/go_router.dart';

import '../features/home/pages/home_page.dart';

final appRouter = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, _) => const HomePage()),
  ],
);
