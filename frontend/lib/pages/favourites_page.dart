import 'package:basement_music/utils/horizontal_space_reducer.dart';
import 'package:basement_music/widgets/favourites_view.dart';
import 'package:flutter/material.dart';

class FavouritesPage extends StatelessWidget {
  const FavouritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(child: HorizontalSpaceReducer(child: FavouritesView())),
    );
  }
}
