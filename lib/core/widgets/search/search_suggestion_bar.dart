import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/route_names.dart';
import '../../providers/repository_providers.dart';
import '../../theme/app_typography.dart';
import '../../theme/app_colors.dart';
import '../../utils/currency_formatter.dart';
import '../../../features/product/domain/models/product_model.dart';

import '../app_image.dart';

class SearchSuggestionBar extends ConsumerStatefulWidget {
  final String initialQuery;
  final ValueChanged<String>? onSearchSubmitted;
  final double width;

  const SearchSuggestionBar({
    super.key,
    this.initialQuery = '',
    this.onSearchSubmitted,
    this.width = double.infinity,
  });

  @override
  ConsumerState<SearchSuggestionBar> createState() =>
      _SearchSuggestionBarState();
}

class _SearchSuggestionBarState extends ConsumerState<SearchSuggestionBar> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();

  OverlayEntry? _overlayEntry;
  List<ProductModel> _suggestions = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _focusNode.addListener(_onFocusChanged);
    _controller.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _hideOverlay();
    _focusNode.removeListener(_onFocusChanged);
    _controller.removeListener(_onQueryChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus) {
      if (_controller.text.trim().isNotEmpty) {
        _fetchSuggestions(_controller.text);
      }
    } else {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted && !_focusNode.hasFocus) {
          _hideOverlay();
        }
      });
    }
  }

  void _onQueryChanged() {
    final query = _controller.text;
    if (query.trim().isEmpty) {
      setState(() {
        _suggestions = [];
      });
      _hideOverlay();
    } else {
      _fetchSuggestions(query);
    }
  }

  Future<void> _fetchSuggestions(String query) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final results = await ref
          .read(productRepositoryProvider)
          .searchProducts(query.trim());
      if (mounted) {
        setState(() {
          _suggestions = results;
          _isLoading = false;
        });
        if (_focusNode.hasFocus && _suggestions.isNotEmpty) {
          _showOverlay();
        } else if (_suggestions.isEmpty) {
          _showOverlay();
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
      return;
    }

    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    final targetWidth = renderBox?.size.width ??
        (widget.width != double.infinity
            ? widget.width
            : MediaQuery.sizeOf(context).width - 32);

    _overlayEntry = OverlayEntry(
      builder: (context) {
        final currentRenderBox = this.context.findRenderObject() as RenderBox?;
        final width = currentRenderBox?.size.width ?? targetWidth;

        double maxHeight = 520.0;
        if (currentRenderBox != null && currentRenderBox.hasSize) {
          try {
            final searchOffset = currentRenderBox.localToGlobal(Offset.zero);
            final screenHeight = MediaQuery.sizeOf(context).height;
            final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
            final calculatedHeight = screenHeight -
                (searchOffset.dy + currentRenderBox.size.height + 8) -
                keyboardHeight -
                90; // Accounts for bottom navigation bar height + a visual gap
            if (calculatedHeight > 240) {
              maxHeight = calculatedHeight;
            }
          } catch (_) {}
        }

        return Positioned(
          width: width,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 48),
            child: TapRegion(
              onTapOutside: (_) => _hideOverlay(),
              child: Material(
                elevation: 10,
                shadowColor: Colors.black26,
                borderRadius: BorderRadius.circular(14),
                color: Colors.white,
                child: Container(
                  width: width,
                  constraints: BoxConstraints(maxHeight: maxHeight),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: _buildOverlayContent(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_overlayEntry!);
  }

  void _hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  Widget _buildOverlayContent() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (_suggestions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text(
          'No medicine suggestions found',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      shrinkWrap: true,
      itemCount: _suggestions.length,
      separatorBuilder: (_, __) => const Divider(
        height: 1,
        color: Color(0xFFF1F5F9),
        indent: 16,
        endIndent: 16,
      ),
      itemBuilder: (context, index) {
        final product = _suggestions[index];
        final fullName = '${product.name} ${product.form}';

        return InkWell(
          onTap: () {
            _hideOverlay();
            _focusNode.unfocus();
            context.pushNamed(
              RouteNames.productDetail,
              pathParameters: {'id': product.id},
            );
          },
          hoverColor: const Color(0xFFF8FAFC),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                // Thumbnail image container
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: AppImage(
                    imageUrl: product.imageUrl,
                    width: 44,
                    height: 44,
                    fit: BoxFit.contain,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(width: 14),

                // Name & Manufacturer
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName,
                        style: AppTypography.h4.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.manufacturer,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11,
                          color: const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        CurrencyFormatter.format(product.price),
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _focusNode.hasFocus
                ? const Color(0xFF3B389E)
                : const Color(0xFFD1D5DB),
            width: 1.5,
          ),
          boxShadow: [
            if (_focusNode.hasFocus)
              const BoxShadow(
                color: Color(0x263B389E),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
          ],
        ),
        child: Row(
          children: [
            // White search surface with a navy brand icon.
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(6),
                  bottomLeft: Radius.circular(6),
                ),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),

            // Input Field
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF1E293B),
                  fontWeight: FontWeight.w400,
                ),
                decoration: const InputDecoration(
                  hintText: 'search medicine, healthcare, personal care',
                  hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                  filled: true,
                  fillColor: Colors.white,
                  hoverColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                  isDense: true,
                ),
                onSubmitted: (value) {
                  _hideOverlay();
                  if (widget.onSearchSubmitted != null) {
                    widget.onSearchSubmitted!(value);
                  } else {
                    context.pushNamed(RouteNames.search);
                  }
                },
              ),
            ),

            // Clear Button 'X'
            if (_controller.text.isNotEmpty)
              IconButton(
                onPressed: () {
                  _controller.clear();
                  setState(() {
                    _suggestions = [];
                  });
                  _hideOverlay();
                },
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}
