import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

class GalleryPhotoViewWrapper<T extends ImageItem, R extends Widget> extends StatefulWidget {
  const GalleryPhotoViewWrapper({
    super.key,
    this.loadingBuilder,
    this.backgroundDecoration,
    this.minScale,
    this.maxScale,
    this.initialIndex = 0,
    required this.galleryItems,
    this.scrollDirection = Axis.horizontal,
    this.captionOpacity = 0.6,
    required this.captionBuilder,
    this.isLikedBuilder,
    this.onLikeToggle,
    this.onDownload,
    this.enableDownload = true,
    this.onSave,
    this.enableSave = true,
    this.startWithControlsVisible = false,
    this.startWithCaptionVisible = false,
  });

  final LoadingBuilder? loadingBuilder;
  final BoxDecoration? backgroundDecoration;
  final dynamic minScale;
  final dynamic maxScale;
  final int initialIndex;
  final List<T> galleryItems;
  final Axis scrollDirection;
  final double captionOpacity;

  final R Function(T) captionBuilder;
  final bool Function(T)? isLikedBuilder;
  final Future<void> Function(T)? onLikeToggle;
  final void Function(T)? onDownload;
  final bool enableDownload;
  final void Function(T)? onSave;
  final bool enableSave;
  final bool startWithControlsVisible;
  final bool startWithCaptionVisible;

  @override
  State<StatefulWidget> createState() => _GalleryPhotoViewWrapperState<T, R>();
}

class _GalleryPhotoViewWrapperState<T extends ImageItem, R extends Widget> extends State<GalleryPhotoViewWrapper<T, R>> {
  late int _currentIndex;
  late PageController _pageController;
  late bool _showControls;
  late bool _showCaption;

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
      if (!_showControls) {
        _showCaption = false;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _showControls = widget.startWithControlsVisible;
    _showCaption = widget.startWithCaptionVisible;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = widget.galleryItems[_currentIndex];
    final isLiked = widget.isLikedBuilder?.call(currentItem) ?? false;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          PhotoViewGallery.builder(
            scrollPhysics: const BouncingScrollPhysics(),
            builder: _buildItem,
            itemCount: widget.galleryItems.length,
            loadingBuilder: widget.loadingBuilder,
            backgroundDecoration: widget.backgroundDecoration ?? const BoxDecoration(color: Colors.black),
            pageController: _pageController,
            onPageChanged: onPageChanged,
            scrollDirection: widget.scrollDirection,
            enableRotation: true,
          ),
          if (_showControls && _currentIndex > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: _buildIconButton(
                  icon: Icons.chevron_left,
                  onPressed: () => _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  ),
                ),
              ),
            ),
          if (_showControls && _currentIndex < widget.galleryItems.length - 1)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _buildIconButton(
                  icon: Icons.chevron_right,
                  onPressed: () => _pageController.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  ),
                ),
              ),
            ),
          if (_showControls)
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              right: 15,
              child: _buildIconButton(
                icon: Icons.close,
                onPressed: () => Navigator.of(context).pop(),
                size: 28,
              ),
            ),
          if (_showControls)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_showCaption)
                      Opacity(
                        opacity: widget.captionOpacity,
                        child: widget.captionBuilder(currentItem),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildIconButton(
                            icon: _showCaption ? Icons.visibility_off : Icons.info_outline,
                            tooltip: _showCaption ? 'Hide details' : 'Show details',
                            onPressed: () => setState(() => _showCaption = !_showCaption),
                            size: 24,
                          ),
                          if (widget.onLikeToggle != null) ...[
                            const SizedBox(width: 12),
                            _buildIconButton(
                              icon: isLiked ? Icons.favorite : Icons.favorite_border_outlined,
                              tooltip: isLiked ? 'Dislike' : 'Like',
                              color: isLiked ? Colors.orangeAccent.withValues(alpha: 0.8) : null,
                              onPressed: () async {
                                await widget.onLikeToggle!(currentItem);
                                if (mounted) setState(() {});
                              },
                              size: 24,
                            ),
                          ],
                          if (widget.onDownload != null) ...[
                            const SizedBox(width: 12),
                            _buildIconButton(
                              icon: Icons.save_outlined,
                              tooltip: 'Download',
                              onPressed: widget.enableDownload ? () => widget.onDownload!(currentItem) : null,
                              size: 24,
                            ),
                          ],
                          if (widget.onSave != null) ...[
                            const SizedBox(width: 12),
                            _buildIconButton(
                              icon: Icons.save_alt_outlined,
                              tooltip: 'Save to device',
                              onPressed: widget.enableSave ? () => widget.onSave!(currentItem) : null,
                              size: 24,
                            ),
                          ],
                          if (!_showCaption) ...[
                            const SizedBox(width: 12),
                            _buildIconButton(
                              icon: Icons.close,
                              tooltip: 'Close',
                              onPressed: () => Navigator.of(context).pop(),
                              size: 24,
                              color: Colors.redAccent.withValues(alpha: 0.5),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback? onPressed,
    String? tooltip,
    double size = 40,
    Color? color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: onPressed == null ? Colors.grey.withValues(alpha: 0.35) : (color ?? Colors.black.withValues(alpha: 0.3)),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: onPressed == null ? Colors.white38 : Colors.white, size: size),
        onPressed: onPressed,
      ),
    );
  }

  PhotoViewGalleryPageOptions _buildItem(BuildContext context, int index) {
    final T item = widget.galleryItems[index];
    final ImageProvider provider = switch (item.resourceType) {
      ResourceType.network => CachedNetworkImageProvider(item.filePath),
      ResourceType.file => FileImage(File(item.filePath)),
      ResourceType.asset => AssetImage(item.filePath),
    };

    return PhotoViewGalleryPageOptions(
      imageProvider: provider,
      initialScale: PhotoViewComputedScale.contained,
      minScale: widget.minScale ?? PhotoViewComputedScale.contained * 0.5,
      maxScale: widget.maxScale ?? PhotoViewComputedScale.covered * 4.0,
      heroAttributes: PhotoViewHeroAttributes(tag: item.id),
      onTapUp: (context, details, controllerValue) => _toggleControls(),
    );
  }
}

enum ResourceType { asset, network, file }

class ImageItem {
  final String id;
  final String filePath;
  final ResourceType resourceType;

  ImageItem({required this.id, required this.filePath, required this.resourceType});
}
