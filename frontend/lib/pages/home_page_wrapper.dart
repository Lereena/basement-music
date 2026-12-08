import 'package:basement_music/bloc/settings_cubit/settings_cubit.dart';
import 'package:basement_music/bloc/wrapped_cubit/wrapped_cubit.dart';
import 'package:basement_music/pages/favourites_page.dart';
import 'package:basement_music/pages/tracks_page.dart';
import 'package:basement_music/utils/horizontal_space_reducer.dart';
import 'package:basement_music/widgets/wrapped/wrapped_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomePageWrapper extends StatelessWidget {
  const HomePageWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final page = BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (prev, curr) => prev.homePage != curr.homePage,
      builder: (_, state) => state.homePage == HomePage.favourites ? const FavouritesPage() : const TracksPage(),
    );

    return BlocBuilder<WrappedCubit, WrappedState>(
      buildWhen: (prev, curr) => prev.showBanner != curr.showBanner,
      builder: (context, wrapped) => Column(
        children: [
          SafeArea(
            bottom: false,
            // Keep the top inset for the page itself while no banner shows.
            top: wrapped.showBanner,
            child: const HorizontalSpaceReducer(child: WrappedBanner()),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              // The banner already consumed the top inset.
              removeTop: wrapped.showBanner,
              child: page,
            ),
          ),
        ],
      ),
    );
  }
}
