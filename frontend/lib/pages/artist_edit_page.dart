import 'package:basement_music/bloc/artist_edit_cubit/artist_edit_cubit.dart';
import 'package:basement_music/bloc/auth_cubit/auth_cubit.dart';
import 'package:basement_music/repositories/artists_repository.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/utils/horizontal_space_reducer.dart';
import 'package:basement_music/utils/pick_and_crop_image.dart';
import 'package:basement_music/widgets/app_bar.dart';
import 'package:basement_music/widgets/dialogs/confirm_action_dialog.dart';
import 'package:basement_music/widgets/image_picker_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class ArtistEditPage extends StatelessWidget {
  final String artistId;

  const ArtistEditPage({super.key, required this.artistId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ArtistEditCubit(artistsRepository: context.read<ArtistsRepository>(), artistId: artistId)..startEditing(),
      child: const _ArtistEdit(),
    );
  }
}

class _ArtistEdit extends StatelessWidget {
  const _ArtistEdit();

  Future<void> _pickImage(BuildContext context) async {
    final state = context.read<ArtistEditCubit>().state;
    final picked = await pickAndCropImage(
      context,
      currentImageUrl: state.currentImageUrl,
      currentBytes: state.pickedBytes,
    );
    if (picked == null || !context.mounted) return;
    context.read<ArtistEditCubit>().pickImage(picked.bytes, picked.name);
  }

  Future<void> _delete(BuildContext context, String name) async {
    final confirmed = await ConfirmActionDialog.show(context: context, title: 'Delete artist "$name"?');
    if (!confirmed || !context.mounted) return;
    context.read<ArtistEditCubit>().delete();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<AuthCubit, bool>((cubit) => cubit.isAdmin);

    return BlocConsumer<ArtistEditCubit, ArtistEditState>(
      listener: (context, state) {
        // `true` tells the artist page underneath that its artist is gone.
        if (state.deleted && context.mounted) {
          context.pop(true);
        } else if (state.saved && context.mounted) {
          context.pop();
        }
        if (state.error && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Something went wrong')));
        }
      },
      builder: (context, state) {
        if (state.loading || state.saving) {
          return Scaffold(
            appBar: BasementAppBar(title: state.name),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          appBar: BasementAppBar(
            title: state.name,
            actions: [
              IconButton(icon: const Icon(Icons.save), onPressed: () => context.read<ArtistEditCubit>().save()),
            ],
          ),
          body: HorizontalSpaceReducer(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 164, maxHeight: 164),
                  child: ImagePickerBox(
                    currentImageUrl: state.currentImageUrl,
                    pickedBytes: state.pickedBytes,
                    onTap: () => _pickImage(context),
                    placeholderIcon: Icons.person,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                TextFormField(
                  decoration: const InputDecoration(label: Text('Name')),
                  initialValue: state.name,
                  onChanged: context.read<ArtistEditCubit>().setName,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  decoration: const InputDecoration(label: Text('Description'), border: OutlineInputBorder()),
                  initialValue: state.description,
                  maxLines: 6,
                  minLines: 3,
                  onChanged: context.read<ArtistEditCubit>().setDescription,
                ),
                const SizedBox(height: AppSpacing.xxl),
                if (isAdmin && !state.hasTracks) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                        side: BorderSide(color: Theme.of(context).colorScheme.error),
                      ),
                      icon: const Icon(Icons.delete_forever_outlined),
                      label: const Text('Delete artist'),
                      onPressed: () => _delete(context, state.name),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
