import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/features/passport/presentation/bloc/passport_bloc.dart';
import 'package:otoklog/features/passport/presentation/widgets/passport_widgets.dart';
import 'package:otoklog/injection_container.dart' as di;

class PassportScreen extends StatelessWidget {
  const PassportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PassportBloc>(
      create: (_) => di.sl<PassportBloc>()..add(const PassportLoadRequested()),
      child: const _PassportView(),
    );
  }
}

class _PassportView extends StatefulWidget {
  const _PassportView();

  @override
  State<_PassportView> createState() => _PassportViewState();
}

class _PassportViewState extends State<_PassportView> {
  final _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryDark,
      body: SafeArea(
        child: BlocBuilder<PassportBloc, PassportState>(
          builder: (context, state) {
            if (state is PassportInitial || state is PassportLoadInProgress) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }
            if (state is PassportLoadFailure) {
              return Center(
                child: Text(
                  state.message,
                  style: const TextStyle(color: Colors.white70),
                ),
              );
            }
            if (state is PassportLoadSuccess) {
              final pages = _buildPages(state);
              return Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (i) => setState(() => _currentPage = i),
                      itemCount: pages.length,
                      itemBuilder: (_, i) => pages[i],
                    ),
                  ),
                  PassportPageDots(count: pages.length, current: _currentPage),
                  const SizedBox(height: 12),
                ],
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  List<Widget> _buildPages(PassportLoadSuccess state) {
    final pages = <Widget>[
      _ProfilePage(
        user: state.user,
        visitedCount: state.visitedIslands.length,
        visitedInhabitedCount: state.visitedInhabitedCount,
        totalIslandCount: state.totalIslandCount,
        totalInhabitedCount: state.totalInhabitedCount,
        pageNumber: 1,
      ),
    ];

    if (state.visitedIslands.isEmpty) {
      pages.add(const PassportEmptyStampsPage(pageNumber: 2));
    } else {
      var pageNum = 2;
      for (var i = 0; i < state.visitedIslands.length; i += 6) {
        final chunk = state.visitedIslands.sublist(
          i,
          min(i + 6, state.visitedIslands.length),
        );
        pages.add(PassportStampPage(islands: chunk, pageNumber: pageNum++));
      }
    }

    return pages;
  }
}

// ── Profile Page ──────────────────────────────────────────────────────────────

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({
    required this.user,
    required this.visitedCount,
    required this.visitedInhabitedCount,
    required this.totalIslandCount,
    required this.totalInhabitedCount,
    required this.pageNumber,
  });

  final dynamic user;
  final int visitedCount;
  final int visitedInhabitedCount;
  final int totalIslandCount;
  final int totalInhabitedCount;
  final int pageNumber;

  // Placeholder data — replace once user model has personal fields
  static const _surname = 'KAčAN';
  static const _givenName = 'JAKOV';
  static const _nationality = 'CROATIA';
  static const _sex = 'M';
  static const _favouriteIsland = 'UGLJAN';

  @override
  Widget build(BuildContext context) {
    final memberSince = DateFormat('MMMM yyyy').format(user.createdAt);
    final initials = ((user.displayName as String?) ?? user.email as String)
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    return PassportPage(
      pageNumber: pageNumber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Passport title ───────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 20,
                height: 1,
                color: AppTheme.primary.withValues(alpha: 0.4),
              ),
              const SizedBox(width: 8),
              Text(
                'ISLAND PASSPORT',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 20,
                height: 1,
                color: AppTheme.primary.withValues(alpha: 0.4),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'REPUBLIKA HRVATSKA',
              style: TextStyle(
                fontSize: 8,
                letterSpacing: 2.5,
                color: AppTheme.primary.withValues(alpha: 0.45),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ── Photo + personal data ────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Passport-style portrait photo
              Container(
                width: 76,
                height: 98,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(1, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: (user.avatarUrl as String?) != null
                      ? Image.network(
                          user.avatarUrl as String,
                          fit: BoxFit.cover,
                        )
                      : ColoredBox(
                          color: AppTheme.primary.withValues(alpha: 0.07),
                          child: Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),

              // Personal data fields
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: PassportField(
                              label: 'NAME',
                              value: _givenName,
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: PassportField(
                              label: 'SURNAME',
                              value: _surname,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: PassportField(
                              label: 'SEX',
                              value: _sex,
                            ),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: PassportField(
                              label: 'NATIONALITY',
                              value: _nationality,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PassportField(
                      label: 'FAVOURITE ISLAND',
                      value: _favouriteIsland,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Divider ──────────────────────────────────────────────
          Divider(color: AppTheme.primary.withValues(alpha: 0.15), height: 1),
          const SizedBox(height: 16),

          // ── Progress bars ────────────────────────────────────────
          PassportIslandProgressBar(
            label: 'INHABITED ISLANDS',
            visited: visitedInhabitedCount,
            total: totalInhabitedCount,
          ),
          const SizedBox(height: 14),
          PassportIslandProgressBar(
            label: 'ALL ISLANDS',
            visited: visitedCount,
            total: totalIslandCount,
          ),

          const Spacer(),

          // ── Member since ─────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 11,
                color: Colors.grey[400],
              ),
              const SizedBox(width: 5),
              Text(
                'Member since $memberSince',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[400],
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
