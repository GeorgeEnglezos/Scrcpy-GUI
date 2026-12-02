/// Text field with an autocomplete list and optional clear/reload buttons.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme_colors.dart';
import 'disabled_fade.dart';

const double _kItemExtent = 44;
const double _kListMaxHeight = 220;

class CustomSearchBar extends StatefulWidget {
  /// Field name. Sits inside the empty field and floats onto the border once
  /// there is a value, so the field stays identifiable.
  final String label;
  final String? value;
  final Function(String) onChanged;
  final VoidCallback? onClear;
  final VoidCallback? onReload;
  final List<String> suggestions;
  final Widget Function(String suggestion)? suggestionLeadingBuilder;

  /// Optional custom matcher. When provided, a suggestion is included if this
  /// returns true. Replaces the default `.contains(query)` check.
  final bool Function(String suggestion, String query)? suggestionMatcher;

  /// Closed list: only an empty field or an exact suggestion reaches
  /// [onChanged]; anything else is reverted when the field loses focus.
  final bool restrictToSuggestions;

  /// Why the input is disabled; non-null greys it out and leads its tooltip.
  final String? disabledReason;

  bool get enabled => disabledReason == null;
  final String? tooltip;

  /// Edits these reject are never applied, e.g. `CustomTextField.digitsOnly`.
  final List<TextInputFormatter>? inputFormatters;

  const CustomSearchBar({
    super.key,
    required this.label,
    required this.onChanged,
    this.value,
    this.onClear,
    this.onReload,
    this.suggestions = const [],
    this.suggestionLeadingBuilder,
    this.suggestionMatcher,
    this.restrictToSuggestions = false,
    this.disabledReason,
    this.tooltip,
    this.inputFormatters,
  });

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();
  final ScrollController _listScroll = ScrollController();

  List<String> _filtered = [];
  int _highlight = 0;
  double _fieldWidth = 300;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value ?? '');
    _focusNode.addListener(_handleFocusChange);
    _focusNode.onKeyEvent = _handleKey;
  }

  @override
  void didUpdateWidget(CustomSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value ?? '';
    }
    if (oldWidget.suggestions != widget.suggestions) _refilter();
  }

  bool _accepts(String text) =>
      !widget.restrictToSuggestions ||
      text.isEmpty ||
      widget.suggestions.contains(text);

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      _open();
      return;
    }
    // Delayed so a tap on a suggestion lands before the list goes away.
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted || _focusNode.hasFocus) return;
      _overlayController.hide();
      if (!_accepts(_controller.text)) {
        _controller.text = widget.value ?? '';
        _refilter();
      }
    });
  }

  /// Shows every option while the field holds a picked value, so the user can
  /// switch without clearing first; filters only while typing something new.
  void _refilter() {
    final q = _controller.text;
    final all = widget.suggestions;
    final List<String> next;
    if (q.isEmpty || all.contains(q)) {
      next = all;
    } else {
      final lower = q.toLowerCase();
      final matcher = widget.suggestionMatcher;
      next = all
          .where(
            (s) => matcher != null
                ? matcher(s, q)
                : s.toLowerCase().contains(lower),
          )
          .toList();
    }
    // Free-text fields start with nothing highlighted, so Enter keeps what
    // was typed instead of swapping in the first partial match.
    final exact = next.indexOf(q);
    setState(() {
      _filtered = next;
      _highlight = exact >= 0
          ? exact
          : (widget.restrictToSuggestions && next.isNotEmpty ? 0 : -1);
    });
  }

  void _open() {
    _refilter();
    if (_filtered.isEmpty) return;
    _overlayController.show();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToHighlight());
  }

  void _onTextChanged(String value) {
    if (_accepts(value)) widget.onChanged(value);
    _refilter();
    if (!_focusNode.hasFocus) return;
    _filtered.isEmpty ? _overlayController.hide() : _overlayController.show();
  }

  void _pick(String suggestion) {
    _controller.text = suggestion;
    _controller.selection = TextSelection.collapsed(offset: suggestion.length);
    widget.onChanged(suggestion);
    _overlayController.hide();
    _refilter();
  }

  void _clear() {
    _controller.clear();
    widget.onClear?.call();
    _refilter();
  }

  void _scrollToHighlight() {
    if (_highlight < 0 || !_listScroll.hasClients) return;
    final top = _highlight * _kItemExtent;
    final view = _listScroll.position.viewportDimension;
    final offset = _listScroll.offset;
    if (top < offset) {
      _listScroll.jumpTo(top);
    } else if (top + _kItemExtent > offset + view) {
      _listScroll.jumpTo(top + _kItemExtent - view);
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape && _overlayController.isShowing) {
      _overlayController.hide();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      if (!_overlayController.isShowing) {
        _open();
        return KeyEventResult.handled;
      }
      if (_filtered.isEmpty) return KeyEventResult.handled;
      final down = key == LogicalKeyboardKey.arrowDown;
      final len = _filtered.length;
      setState(() {
        _highlight = _highlight < 0
            ? (down ? 0 : len - 1)
            : (_highlight + (down ? 1 : -1)) % len;
      });
      _scrollToHighlight();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter &&
        _overlayController.isShowing &&
        _highlight >= 0 &&
        _highlight < _filtered.length) {
      _pick(_filtered[_highlight]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    _listScroll.dispose();
    super.dispose();
  }

  Widget _buildList(BuildContext context) {
    final current = _controller.text;
    return Positioned(
      width: _fieldWidth,
      child: CompositedTransformFollower(
        link: _layerLink,
        targetAnchor: Alignment.bottomLeft,
        offset: const Offset(0, 4),
        child: TapRegion(
          groupId: _layerLink,
          child: Material(
            color: context.appSurface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: context.appDivider),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: _kListMaxHeight),
              child: ListView.builder(
                controller: _listScroll,
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemExtent: _kItemExtent,
                itemCount: _filtered.length,
                itemBuilder: (context, index) {
                  final item = _filtered[index];
                  final leading = widget.suggestionLeadingBuilder?.call(item);
                  final selected = item == current;
                  return InkWell(
                    onTap: () => _pick(item),
                    child: Container(
                      color: index == _highlight
                          ? context.appPrimary.withValues(alpha: 0.12)
                          : null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: kRowHorizontalPadding,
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
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: selected
                                    ? context.appTextPrimary
                                    : context.appTextSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check,
                              size: 18,
                              color: context.appPrimary,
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
  }

  Widget _suffix(BuildContext context) {
    final hasText = _controller.text.isNotEmpty;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.onReload != null)
          IconButton(
            tooltip: 'Reload list',
            icon: Icon(Icons.refresh, color: context.appPrimary, size: 20),
            onPressed: widget.enabled ? widget.onReload : null,
          ),
        if (hasText && widget.onClear != null)
          IconButton(
            tooltip: 'Clear',
            icon: Icon(Icons.close, color: context.appPrimary, size: 20),
            onPressed: widget.enabled ? _clear : null,
          )
        else if (widget.suggestions.isNotEmpty)
          IconButton(
            tooltip: 'Show options',
            icon: Icon(Icons.arrow_drop_down, color: context.appTextSecondary),
            onPressed: widget.enabled
                ? () {
                    _focusNode.requestFocus();
                    _open();
                  }
                : null,
          ),
        const SizedBox(width: 4),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final field = LayoutBuilder(
      builder: (context, constraints) {
        _fieldWidth = constraints.maxWidth;
        return OverlayPortal(
          controller: _overlayController,
          overlayChildBuilder: _buildList,
          child: CompositedTransformTarget(
            link: _layerLink,
            child: TapRegion(
              groupId: _layerLink,
              onTapOutside: (_) {
                if (_focusNode.hasFocus) _focusNode.unfocus();
              },
              child: DisabledFade(
                enabled: widget.enabled,
                child: SizedBox(
                  height: kRowHeight,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    groupId: _layerLink,
                    onChanged: _onTextChanged,
                    inputFormatters: widget.inputFormatters,
                    onTap: () {
                      if (!_overlayController.isShowing) _open();
                    },
                    enabled: widget.enabled,
                    style: TextStyle(
                      color: context.appTextPrimary,
                      fontSize: kFontSize,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: context.fieldDecoration(
                      widget.label,
                      suffix: _suffix(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    return OptionTooltip(
      message: widget.tooltip,
      disabledReason: widget.disabledReason,
      child: field,
    );
  }
}
