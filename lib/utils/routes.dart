import 'package:go_router/go_router.dart';
import '../screens/splash_screen.dart';
import '../screens/onboarding_page.dart';
import '../screens/login_page.dart';
import '../screens/register_page.dart';
import '../screens/home_page.dart';
import '../screens/create_project_page.dart';
import '../screens/project_detail_page.dart';
import '../screens/scan_page.dart';
import '../screens/scan_review_page.dart';
import '../screens/layout_editor_page.dart';
import '../screens/style_selection_page.dart';
import '../screens/prompt_page.dart';
import '../screens/render_loading_page.dart';
import '../screens/result_page.dart';
import '../screens/project_summary_page.dart';
import '../screens/settings_page.dart';
import '../screens/help_page.dart';
import '../screens/feedback_page.dart';
import '../utils/constants.dart';

/// Uygulama route yapılandırması
final appRouter = GoRouter(
  initialLocation: AppConstants.routeSplash,
  routes: [
    GoRoute(
      path: AppConstants.routeSplash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppConstants.routeOnboarding,
      builder: (context, state) => const OnboardingPage(),
    ),
    GoRoute(
      path: AppConstants.routeLogin,
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: AppConstants.routeRegister,
      builder: (context, state) => const RegisterPage(),
    ),
    GoRoute(
      path: AppConstants.routeHome,
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: AppConstants.routeCreateProject,
      builder: (context, state) => const CreateProjectPage(),
    ),
    GoRoute(
      path: '${AppConstants.routeProjectDetail}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return ProjectDetailPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: '${AppConstants.routeScan}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return ScanPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: '${AppConstants.routeScanReview}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return ScanReviewPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: '${AppConstants.routeLayoutEditor}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return LayoutEditorPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: '${AppConstants.routeStyleSelection}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return StyleSelectionPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: '${AppConstants.routePrompt}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return PromptPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: '${AppConstants.routeRenderLoading}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return RenderLoadingPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: '${AppConstants.routeResult}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return ResultPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: '${AppConstants.routeProjectSummary}/:projectId',
      builder: (context, state) {
        final projectId = state.pathParameters['projectId']!;
        return ProjectSummaryPage(projectId: projectId);
      },
    ),
    GoRoute(
      path: AppConstants.routeSettings,
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: AppConstants.routeHelp,
      builder: (context, state) => const HelpPage(),
    ),
    GoRoute(
      path: AppConstants.routeFeedback,
      builder: (context, state) => const FeedbackPage(),
    ),
  ],
);

