import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthBloc>().state is AuthAuthenticated
        ? (context.read<AuthBloc>().state as AuthAuthenticated).user
        : null;
    final image = user?.avatarUrl;
    final name = user?.displayName;

    return FScaffold(
      childPad: false,
      header: FHeader(
        title: Text('Map'),
        suffixes: [
          FAvatar(
            image: NetworkImage(image ?? ''),
            fallback: Center(
              child: Text(user?.displayName?[0].toUpperCase() ?? '?'),
            ),
          ),
        ],
      ),
      child: Center(
        child: SizedBox.expand(
          child: ColoredBox(color: context.theme.colors.primary),
        ),
        // child: Column(
        //   mainAxisAlignment: .center,
        //   crossAxisAlignment: .center,
        //   spacing: 16,
        //   children: [
        //     Text('Map Screen'),
        //     FButton(
        //       onPress: () =>
        //           context.read<AuthBloc>().add(AuthLogoutRequested()),
        //       child: Text('Sign out'),
        //     ),
        //   ],
        // ),
      ),
    );
  }
}
