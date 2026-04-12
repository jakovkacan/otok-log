import 'package:forui/assets.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:salomon_bottom_bar/salomon_bottom_bar.dart';

class MainAppShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainAppShell({super.key, required this.navigationShell});

  @override
  State<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends State<MainAppShell> {
  late final GoRouter _router;
  Future<bool> _showExitConfirmDialog(BuildContext context) async {
    final localizations = AppLocalizations.of(context)!;

    return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('localizations.exitConfirmationTitle'),
            content: Text('localizations.exitConfirmationContent'),
            actions: <Widget>[
              TextButton(
                onPressed: () => _router.pop(false), // Stay in app
                child: Text('localizations.cancel'),
              ),
              TextButton(
                onPressed: () => _router.pop(true), // Exit app
                child: Text('localizations.exitConfirm'),
              ),
            ],
          ),
        ) ??
        false; // Return false if dialog is dismissed
  }

  @override
  void initState() {
    super.initState();
    _router = GoRouter.of(context);
  }

  void onTap(int index) => widget.navigationShell.goBranch(
    index,
    initialLocation: index == widget.navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final Size size = MediaQuery.of(context).size;

    return PopScope(
      canPop: false, // We will handle the pop manually.
      onPopInvoked: (bool didPop) async {
        if (didPop) {
          return; // If a pop already happened, do nothing.
        }

        final currentLocation = _router.state.path;

        // Define the top-level routes for your tabs.
        final topLevelRoutes = [
          AppRoutePaths.trips,
          AppRoutePaths.explore,
          AppRoutePaths.map,
          AppRoutePaths.friends,
          AppRoutePaths.passport,
        ];

        // Check if the current location is one of the top-level tab screens.
        final isAtTopLevel = topLevelRoutes.contains(currentLocation);

        if (isAtTopLevel) {
          // If at a top-level screen, show the exit confirmation dialog.
          final bool shouldExit = await _showExitConfirmDialog(context);
          if (shouldExit) {
            await SystemNavigator.pop();
          }
        } else {
          // If not at a top-level screen (e.g., on a details page),
          // just pop the current route.
          _router.pop();
        }
      },
      child: Scaffold(
        body: widget.navigationShell,
        // This displays the current page based on the active branch
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(0, 5, 0, 10),
          child: SalomonBottomBar(
            currentIndex: widget.navigationShell.currentIndex,
            onTap: (index) {
              // Use goBranch to switch to the Desired Tab/Branch
              // The index passed to goBranch matches the order of Banches
              // in your StatefulShellRoute.indexedStack
              widget.navigationShell.goBranch(
                index,
                // Support normal navigation behavior (e.g. popping a page)
                // when re-selecting a tab that is already active.
                initialLocation: index == widget.navigationShell.currentIndex,
              );
            },
            items: [
              /// Trips
              SalomonBottomBarItem(
                icon: Icon(FIcons.luggage),
                title: Text('Trips'),
                // selectedColor: Colors.blue,
              ),

              /// Explore
              SalomonBottomBarItem(
                icon: Icon(FIcons.compass),
                title: Text('Explore'),
                // selectedColor: AppTheme.themeBlue,
              ),

              /// Map
              SalomonBottomBarItem(
                icon: Icon(FIcons.map),
                title: Text('Map'),
                // selectedColor: AppTheme.themeGreen,
              ),

              /// Friends
              SalomonBottomBarItem(
                icon: Icon(FIcons.users),
                title: Text('Friends'),
                // selectedColor: AppTheme.themeGreenLight,
              ),

              /// Passport
              SalomonBottomBarItem(
                icon: Icon(FIcons.bookMarked),
                title: Text('Passport'),
                // selectedColor: AppTheme.themeBlueLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BNBCustomePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    Path path = Path()..moveTo(0, 20);
    path.quadraticBezierTo(size.width * .20, 0, size.width * .35, 0);
    path.quadraticBezierTo(size.width * .40, 0, size.width * .40, 20);
    path.arcToPoint(
      Offset(size.width * .60, 20),
      radius: Radius.circular(10.0),
      clockwise: false,
    );

    path.quadraticBezierTo(size.width * .60, 0, size.width * .65, 0);
    path.quadraticBezierTo(size.width * .80, 0, size.width, 20);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawShadow(path, Colors.black, 5, true);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
