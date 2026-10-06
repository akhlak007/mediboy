import 'dart:async';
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
  static const List<String> _hintKeywords = [
    'Doctor',
    'Napa',
    'Baby Care',
    'Vitamins',
    'Diabetes',
    'Sanitary Pad',
    'Healthcare',
    'Medicine',
    'Insulin',
    'Supplements',
    'First Aid',
  ];

  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();

  OverlayEntry? _overlayEntry;
  List<ProductModel> _suggestions = [];
  bool _isLoading = false;

  Timer? _hintTimer;
  final ValueNotifier<int> _hintIndex = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _focusNode.addListener(_onFocusChanged);
    _controller.addListener(_onQueryChanged);
    _startHintAnimation();
  }

  void _startHintAnimation() {
    _hintTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted && !_focusNode.hasFocus && _controller.text.isEmpty) {
        _hintIndex.value = (_hintIndex.value + 1) % _hintKeywords.length;
      }
    });
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _hintIndex.dispose();
    _hideOverlay();
    _focusNode.removeListener(_onFocusChanged);
    _controller.removeListener(_onQueryChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    setState(() {});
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
    final targetWidth =
        renderBox?.size.width ??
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
            final calculatedHeight =
                screenHeight -
                (searchOffset.dy + currentRenderBox.size.height + 8) -
                keyboardHeight -
                150;

            maxHeight = calculatedHeight.clamp(120.0, 800.0);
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
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _focusNode.hasFocus
                ? AppColors.primary
                : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: [
            if (_focusNode.hasFocus)
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              )
            else
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
          ],
        ),
        child: Row(
          children: [
            // Outlined Search Icon on Left
            const Padding(
              padding: EdgeInsets.only(left: 12, right: 8),
              child: Icon(
                Icons.search_rounded,
                color: Color(0xFF64748B),
                size: 22,
              ),
            ),

            // Center Input / Rotating Hint Area
            Expanded(
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Animated Rotating Hint Text (Arogga style)
                  if (_controller.text.isEmpty)
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: IgnorePointer(
                          child: ClipRect(
                            child: ValueListenableBuilder<int>(
                              valueListenable: _hintIndex,
                              builder: (context, index, _) => AnimatedSwitcher(
                                duration: const Duration(milliseconds: 600),
                                switchInCurve: Curves.easeInOutCubic,
                                switchOutCurve: Curves.easeInOutCubic,
                                layoutBuilder:
                                    (currentChild, previousChildren) {
                                      return Stack(
                                        alignment: Alignment.centerLeft,
                                        children: <Widget>[
                                          ...previousChildren,
                                          if (currentChild != null)
                                            currentChild,
                                        ],
                                      );
                                    },
                                transitionBuilder: (child, animation) {
                                  final isIncoming =
                                      child.key == ValueKey<int>(index);
                                  final slide = Tween<Offset>(
                                    begin: Offset(0, isIncoming ? 1 : -1),
                                    end: Offset.zero,
                                  ).animate(animation);

                                  return SlideTransition(
                                    position: slide,
                                    child: child,
                                  );
                                },
                                child: Text(
                                  'Search "${_hintKeywords[index]}"',
                                  key: ValueKey<int>(index),
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Actual Text Input
                  TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w400,
                    ),
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: Colors.transparent,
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
                ],
              ),
            ),

            // Right side: Close 'X' button or Vertical Divider + Mic Icon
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
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 1,
                    height: 18,
                    color: const Color(0xFFE2E8F0),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Icon(
                      Icons.mic_none_rounded,
                      size: 20,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
