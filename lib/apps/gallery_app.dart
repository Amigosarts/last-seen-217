import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/phone_state.dart';
import '../app/theme.dart';

/// Pebble OS Gallery app driven by `items.json` and engine state.
/// Shows tinted placeholders with asset IDs, empty frames for lost photos,
/// and the locked "217" album (puzzle built in Prompt 5).
class GalleryAppScreen extends ConsumerStatefulWidget {
  const GalleryAppScreen({super.key});

  @override
  ConsumerState<GalleryAppScreen> createState() => _GalleryAppScreenState();
}

class _GalleryAppScreenState extends ConsumerState<GalleryAppScreen> {
  PhoneItemMeta? _openedPhoto;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(phoneStateProvider.notifier).ensureLoaded();
      ref.read(phoneStateProvider.notifier).clearAppBadge(PebbleAppId.gallery);
    });
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(phoneStateProvider);
    final opened = _openedPhoto;

    if (opened != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _openedPhoto = null);
        },
        child: _GalleryPhotoViewer(
          meta: opened,
          onClose: () => setState(() => _openedPhoto = null),
        ),
      );
    }

    final allPhotos = phone.catalog
        .itemsForApp('gallery')
        .where((m) => m.item.albumId == null)
        .where((m) =>
            phone.ownedItems.contains(m.item.id) ||
            phone.lostItems.contains(m.item.id))
        .toList(growable: false);

    final album217Locked = phone.isAlbumLocked('217');
    final album217Items = phone.catalog
        .itemsForApp('gallery')
        .where((m) => m.item.albumId == '217')
        .toList(growable: false);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;

    return PebbleAppScaffold(
      appId: PebbleAppId.gallery,
      subtitle: 'Photos',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        children: [
          if (album217Items.isNotEmpty) ...[
            _LockedAlbumCard(
              albumName: '217',
              count: album217Items.length,
              locked: album217Locked,
              onTap: () {
                if (album217Locked) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Album 217 is locked.'),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 16),
          ],
          if (allPhotos.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No photos yet.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: PebbleColors.rain,
                    ),
                textAlign: TextAlign.center,
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: allPhotos.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: largeText ? 1 : 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: largeText ? 2.2 : 0.92,
              ),
              itemBuilder: (context, index) {
                final meta = allPhotos[index];
                final isLost = phone.lostItems.contains(meta.item.id) &&
                    !phone.ownedItems.contains(meta.item.id);
                if (isLost) {
                  return _EmptyPhotoFrame(
                    key: ValueKey('lost_${meta.item.id}'),
                    itemId: meta.item.id,
                  );
                }
                return _PhotoTile(
                  key: ValueKey('photo_${meta.item.id}'),
                  meta: meta,
                  onTap: () => setState(() => _openedPhoto = meta),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _LockedAlbumCard extends StatelessWidget {
  const _LockedAlbumCard({
    required this.albumName,
    required this.count,
    required this.locked,
    required this.onTap,
  });

  final String albumName;
  final int count;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: locked
          ? 'Album $albumName, locked, $count items'
          : 'Album $albumName, $count items',
      excludeSemantics: true,
      child: Material(
        color: PebbleColors.slate.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: locked
                    ? PebbleColors.rain.withValues(alpha: 0.35)
                    : PebbleColors.lamp.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: PebbleColors.nightDeep,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: PebbleColors.hairline),
                  ),
                  child: Icon(
                    locked ? Icons.lock_outline_rounded : Icons.photo_library_outlined,
                    color: locked ? PebbleColors.rain : PebbleColors.lamp,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        albumName,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        locked ? 'Locked · $count photos' : '$count photos',
                        style: textTheme.labelMedium?.copyWith(
                          color: PebbleColors.rain,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.meta,
    required this.onTap,
  });

  final PhoneItemMeta meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tint = _placeholderTint(meta.item.id);

    return Semantics(
      button: true,
      label: 'Photo ${meta.item.title}, asset ${meta.item.id}',
      excludeSemantics: true,
      child: Material(
        color: PebbleColors.slate,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: PebbleColors.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: PebbleColors.mist.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(
                          meta.item.id,
                          style: textTheme.labelMedium?.copyWith(
                            color: PebbleColors.mist.withValues(alpha: 0.72),
                            fontSize: 10.5,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  meta.item.title,
                  style: textTheme.labelLarge?.copyWith(fontSize: 13.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyPhotoFrame extends StatelessWidget {
  const _EmptyPhotoFrame({
    super.key,
    required this.itemId,
  });

  final String itemId;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Empty photo frame',
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: PebbleColors.nightDeep.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: PebbleColors.rain.withValues(alpha: 0.28),
            width: 1,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.crop_free_rounded,
            color: PebbleColors.rain.withValues(alpha: 0.32),
            size: 26,
          ),
        ),
      ),
    );
  }
}

class _GalleryPhotoViewer extends StatelessWidget {
  const _GalleryPhotoViewer({
    required this.meta,
    required this.onClose,
  });

  final PhoneItemMeta meta;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tint = _placeholderTint(meta.item.id);

    return Scaffold(
      backgroundColor: PebbleColors.nightDeep,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Close photo',
                    child: IconButton(
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: onClose,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: PebbleColors.mist,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      meta.item.title,
                      style: textTheme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(
                      aspectRatio: 4 / 5,
                      child: Container(
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: PebbleColors.mist.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              meta.item.id,
                              style: textTheme.titleMedium?.copyWith(
                                color: PebbleColors.mist.withValues(alpha: 0.8),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (meta.item.dateLabel != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        meta.item.dateLabel!,
                        style: textTheme.labelMedium?.copyWith(
                          color: PebbleColors.rain,
                        ),
                      ),
                    ],
                    if (meta.item.caption.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        meta.item.caption,
                        style: textTheme.bodyLarge,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _placeholderTint(String id) {
  final hash = id.codeUnits.fold<int>(0, (sum, c) => (sum * 31 + c) & 0xFFFF);
  final variants = [
    PebbleColors.slateSoft,
    const Color(0xFF212B42),
    const Color(0xFF28253A),
    const Color(0xFF1F2A38),
  ];
  return variants[hash % variants.length];
}
