import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:otoklog/core/theme/app_theme.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/auth/domain/entities/user.dart';
import 'package:otoklog/features/auth/domain/enums/user_role.dart';

class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _FriendsView();
  }
}

class _FriendsView extends StatelessWidget {
  const _FriendsView();

  static final _mockFriends = [
    _FriendData(
      user: User(
        id: 'mock-friend-1',
        displayName: 'Ana Horvat',
        email: 'ana.horvat@example.com',
        visitedIslandIds: const [],
        wishlistedIslandIds: const [],
        createdAt: DateTime(2023, 3, 15),
        role: UserRole.user,
      ),
      visitedCount: 23,
      initials: 'AH',
      color: const Color(0xFF1B5E20),
    ),
    _FriendData(
      user: User(
        id: 'mock-friend-2',
        displayName: 'Marko Babić',
        email: 'marko.babic@example.com',
        visitedIslandIds: const [],
        wishlistedIslandIds: const [],
        createdAt: DateTime(2022, 7, 4),
        role: UserRole.user,
      ),
      visitedCount: 47,
      initials: 'MB',
      color: const Color(0xFF1A237E),
    ),
    _FriendData(
      user: User(
        id: 'mock-friend-3',
        displayName: 'Petra Kovač',
        email: 'petra.kovac@example.com',
        visitedIslandIds: const [],
        wishlistedIslandIds: const [],
        createdAt: DateTime(2024, 1, 20),
        role: UserRole.user,
      ),
      visitedCount: 12,
      initials: 'PK',
      color: const Color(0xFF880E4F),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final userId = authState is AuthAuthenticated ? authState.user.id : null;
    final inviteLink = 'https://otoklog.app/add-friend?uid=${userId ?? 'me'}';

    return FScaffold(
      childPad: false,
      header: FHeader(title: const Text('Friends')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          _InviteCard(link: inviteLink),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'YOUR FRIENDS',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
                color: Colors.grey[500],
              ),
            ),
          ),
          ..._mockFriends.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FriendTile(
                friend: f,
                onTap: () => context.push(
                  AppRoutePaths.friendDetail,
                  extra: {'user': f.user},
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const _AddFriendTile(),
        ],
      ),
    );
  }
}

// ── Invite card ───────────────────────────────────────────────────────────────

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.link});

  final String link;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.link, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text(
                'Your friend link',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    link,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      fontFamily: 'monospace',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _copyLink(context, link),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy link'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _copyLink(BuildContext context, String link) {
    Clipboard.setData(ClipboardData(text: link));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Link copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.primaryDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

// ── Friend tile ───────────────────────────────────────────────────────────────

class _FriendData {
  const _FriendData({
    required this.user,
    required this.visitedCount,
    required this.initials,
    required this.color,
  });

  final User user;
  final int visitedCount;
  final String initials;
  final Color color;
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({required this.friend, required this.onTap});

  final _FriendData friend;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _Avatar(initials: friend.initials, color: friend.color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.user.displayName ?? friend.user.email,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${friend.visitedCount} islands visited',
                    style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Add friend tile ───────────────────────────────────────────────────────────

class _AddFriendTile extends StatelessWidget {
  const _AddFriendTile();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_add_outlined,
                color: AppTheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add a friend',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Paste their link or scan a QR code',
                    style: TextStyle(fontSize: 13, color: Color(0xFF888888)),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: AppTheme.primary.withValues(alpha: 0.5),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Avatar ────────────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, required this.color});

  final String initials;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
