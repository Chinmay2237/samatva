import 'dart:async';

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/categories.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/buttons.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/fields.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import 'group_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<SearchHit> _results = const [];
  bool _loading = false;
  String? _error;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    setState(() {
      _query = value.trim();
      if (_query.length < 2) {
        _results = const [];
        _loading = false;
        _error = null;
      } else {
        _loading = true;
      }
    });
    if (_query.length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 320), _search);
  }

  Future<void> _search() async {
    final query = _query;
    try {
      final results = await AppScope.read(context).search(query);
      if (!mounted || query != _query) return;
      setState(() {
        _results = results;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Search is unavailable right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = Layout.pagePadding(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AuroraBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GlassSearchBar(
                        controller: _controller,
                        hint: 'Search every expense',
                        autofocus: true,
                        onChanged: _onChanged,
                        onClear: () => setState(() {
                          _query = '';
                          _results = const [];
                          _error = null;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(pad.left, 16, pad.right, 40),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(maxWidth: Layout.maxContent),
                        child: _buildBody(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_query.length < 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          const Text(
            'Find any receipt',
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 23,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.8,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Search by what it was, across every circle you belong to.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: AppColors.inkDim,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final suggestion in const [
                'villa',
                'dinner',
                'cab',
                'groceries',
                'beach',
              ])
                ScaleTap(
                  haptics: false,
                  onTap: () {
                    _controller.text = suggestion;
                    _controller.selection = TextSelection.collapsed(
                      offset: suggestion.length,
                    );
                    _onChanged(suggestion);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Text(
                      suggestion,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    }

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 50),
        child: LoadingView(label: 'Looking through the ledger…'),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 30),
        child: ErrorView(message: _error!, onRetry: _search),
      );
    }
    if (_results.isEmpty) {
      return EmptyState(
        icon: Icons.manage_search_rounded,
        title: 'No receipts match “$_query”',
        message: 'Try a shorter word, or the name of the place.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Text(
            '${_results.length} ${_results.length == 1 ? 'MATCH' : 'MATCHES'}',
            style: AppText.label.copyWith(fontSize: 9.5),
          ),
        ),
        Glass(
          radius: 22,
          blur: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < _results.length; i++)
                Column(
                  children: [
                    if (i > 0) const GlassDivider(opacity: 0.05),
                    _ResultTile(
                      hit: _results[i],
                      onTap: () => openGroup(context, _results[i].groupId),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.hit, required this.onTap});

  final SearchHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = categoryOf(hit.category);
    return ScaleTap(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            CategoryBadge(icon: meta.icon, color: meta.color, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hit.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${hit.emoji} ${hit.groupName} · ${shortDate(hit.spentAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.inkDim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              money(hit.amountCents, currency: hit.currency),
              style: AppText.number.copyWith(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
