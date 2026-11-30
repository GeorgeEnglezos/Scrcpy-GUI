/// Search bar with autocomplete dropdown and optional clear/reload buttons
library;

import 'package:flutter/material.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme_colors.dart';
import 'disabled_fade.dart';

class CustomSearchBar extends StatefulWidget {
  final String hintText;
  final String? value;
  final Function(String) onChanged;
  final VoidCallback? onClear;
  final VoidCallback? onReload;
  final List<String> suggestions;
  final Widget Function(String suggestion)? suggestionLeadingBuilder;

  /// Optional custom matcher. When provided, a suggestion is included if this
  /// returns true. Replaces the default `.contains(query)` check.
  final bool Function(String suggestion, String query)? suggestionMatcher;

  /// Why the input is disabled; non-null greys it out and leads its tooltip.
  final String? disabledReason;

  bool get enabled => disabledReason == null;
  final String? tooltip;

  const CustomSearchBar({
    super.key,
    required this.hintText,
    required this.onChanged,
    this.value,
    this.onClear,
    this.onReload,
    this.suggestions = const [],
    this.suggestionLeadingBuilder,
    this.suggestionMatcher,
    this.disabledReason,
    this.tooltip,
  });

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> {
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();

  /// List of suggestions filtered by current input
  List<String> _filteredSuggestions = [];

  /// Flag to prevent overlay from hiding during suggestion selection
  bool _isSelectingSuggestion = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value ?? '');
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(CustomSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value ?? '';
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
    }

    if (oldWidget.suggestions != widget.suggestions) {
      _updateFilteredSuggestions();
    }
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      _updateFilteredSuggestions();
      if (_filteredSuggestions.isNotEmpty) _overlayController.show();
    } else {
      if (!_isSelectingSuggestion) {
        Future.delayed(const Duration(milliseconds: 150), () {
          if (mounted && !_isSelectingSuggestion) _overlayController.hide();
        });
      }
    }
  }

  void _updateFilteredSuggestions() {
    setState(() {
      final query = _controller.text;
      if (query.isEmpty) {
        _filteredSuggestions = widget.suggestions;
      } else {
        final q = query.toLowerCase();
        final matcher = widget.suggestionMatcher;
        _filteredSuggestions = widget.suggestions
            .where(
              (s) => matcher != null
                  ? matcher(s, query)
                  : s.toLowerCase().contains(q),
            )
            .toList();
      }
    });
  }

  void _onTextChanged(String value) {
    widget.onChanged(value);
    _updateFilteredSuggestions();

    if (_focusNode.hasFocus) {
      if (_filteredSuggestions.isNotEmpty) {
        _overlayController.show();
      } else {
        _overlayController.hide();
      }
    }
  }

  void _onSuggestionTap(String suggestion) {
    _isSelectingSuggestion = true;
    setState(() {
      _controller.text = suggestion;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: suggestion.length),
      );
    });
    widget.onChanged(suggestion);
    _overlayController.hide();
    _isSelectingSuggestion = false;
  }

  void _onClear() {
    _controller.clear();
    widget.onClear?.call();
    _updateFilteredSuggestions();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = context.appTextSecondary;
    final searchBar = OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (context) {
        final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
        final width = renderBox?.size.width ?? 300;

        return Positioned(
          width: width,
          child: CompositedTransformFollower(
            link: _layerLink,
            targetAnchor: Alignment.bottomLeft,
            followerAnchor: Alignment.topLeft,
            offset: const Offset(0, 4),
            child: TapRegion(
              onTapOutside: (_) {
                if (_focusNode.hasFocus) _focusNode.unfocus();
              },
              child: Material(
                color: context.appSurface,
                elevation: 8,
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: _filteredSuggestions.length,
                    itemBuilder: (context, index) {
                      final item = _filteredSuggestions[index];
                      final leading = widget.suggestionLeadingBuilder?.call(
                        item,
                      );
                      return InkWell(
                        onTap: () => _onSuggestionTap(item),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: kRowHorizontalPadding,
                            vertical: kRowVerticalPadding,
                          ),
                          child: Row(
                            children: [
                              if (leading != null) ...[
                                leading,
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: Text(
                                  item,
                                  style: TextStyle(
                                    color: textColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: DisabledFade(
          enabled: widget.enabled,
          child: GestureDetector(
            onTap: () {
              if (_focusNode.hasFocus && !_overlayController.isShowing) {
                _updateFilteredSuggestions();
                if (_filteredSuggestions.isNotEmpty) _overlayController.show();
              }
            },
            child: Container(
              height: kRowHeight,
              decoration: BoxDecoration(
                color: context.appInputFill,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: textColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: kRowHorizontalPadding,
                      ),
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        onChanged: _onTextChanged,
                        enabled: widget.enabled,
                        style: TextStyle(
                          color: textColor,
                          fontSize: kFontSize,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: widget.hintText,
                          hintStyle: TextStyle(
                            color: textColor.withValues(alpha: 0.6),
                            fontSize: kLabelFontSize,
                            fontWeight: FontWeight.w500,
                          ),
                          // The container draws the border; suppress the
                          // theme-level input borders too, border: alone isn't enough.
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: kRowVerticalPadding / 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (widget.onReload != null)
                    IconButton(
                      icon: Icon(
                        Icons.refresh,
                        color: context.appPrimary,
                        size: 20,
                      ),
                      onPressed: widget.enabled ? widget.onReload : null,
                    ),
                  if (widget.onClear != null)
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: context.appPrimary,
                        size: 20,
                      ),
                      onPressed: widget.enabled ? _onClear : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return OptionTooltip(
      message: widget.tooltip,
      disabledReason: widget.disabledReason,
      child: searchBar,
    );
  }
}
