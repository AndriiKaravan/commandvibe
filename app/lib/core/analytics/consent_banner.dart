import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/design/app_banner.dart';
import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Asks once whether anonymous usage statistics may be collected; gone after the first answer.
class ConsentBanner extends StatelessWidget {
  const ConsentBanner({super.key, required this.analytics});

  final AppAnalytics analytics;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: analytics,
    builder: (context, _) {
      if (analytics.choice != AnalyticsChoice.unknown) {
        return const SizedBox.shrink();
      }
      final l10n = AppLocalizations.of(context);
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          // Both answers are equal: the same size, one outlined and one filled.
          child: AppBanner(
            message: analytics.measuresAds
                ? l10n.analyticsBannerTextAds
                : l10n.analyticsBannerText,
            actions: [
              AppButton.secondary(
                key: const Key('analytics-decline'),
                label: l10n.analyticsDecline,
                onPressed: analytics.deny,
              ),
              AppButton.primary(
                key: const Key('analytics-accept'),
                label: l10n.analyticsAccept,
                onPressed: analytics.grant,
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Lets a page that has its own place for the question (the content beside a side rail) take it over.
class _ConsentSlot extends ChangeNotifier {
  int _claims = 0;

  bool get claimed => _claims > 0;

  void claim() {
    _claims++;
    notifyListeners();
  }

  /// Called while the tree is being taken down, when nothing may be rebuilt: the frame is told after it.
  void release() {
    _claims--;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) {
        notifyListeners();
      }
    });
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _ConsentScope extends InheritedWidget {
  const _ConsentScope({
    required this.slot,
    required this.analytics,
    required super.child,
  });

  final _ConsentSlot slot;
  final AppAnalytics analytics;

  @override
  bool updateShouldNotify(_ConsentScope oldWidget) => false;
}

/// The page with the consent question under it: while the banner is there the page ends above it, so
/// nothing is covered, and when it is answered the page takes the room back.
class ConsentFrame extends StatefulWidget {
  const ConsentFrame({
    super.key,
    required this.analytics,
    required this.child,
    this.hidden = false,
  });

  final AppAnalytics analytics;
  final Widget child;

  /// A screen with nobody to answer, such as a TV in a meeting room, shows no question.
  final bool hidden;

  @override
  State<ConsentFrame> createState() => _ConsentFrameState();
}

class _ConsentFrameState extends State<ConsentFrame> {
  final _slot = _ConsentSlot();

  @override
  void dispose() {
    _slot.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ConsentScope(
    slot: _slot,
    analytics: widget.analytics,
    child: ListenableBuilder(
      listenable: Listenable.merge([widget.analytics, _slot]),
      builder: (context, _) {
        // While the keyboard is up the question waits: the page below it already ends at the
        // keyboard, and a banner under it would take that room a second time.
        final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
        final asking =
            !typing &&
            !widget.hidden &&
            widget.analytics.choice == AnalyticsChoice.unknown &&
            !_slot.claimed;
        // The same widgets whether the banner is there or not: a different parent would rebuild the
        // whole app under it, and the person would lose what they had typed.
        return Column(
          children: [
            Expanded(
              // The banner takes the bottom inset, so the page must not pad for it as well.
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: asking,
                child: widget.child,
              ),
            ),
            if (asking) ConsentBanner(analytics: widget.analytics),
          ],
        );
      },
    ),
  );
}

/// Wraps the content area beside a side rail: the question sits at its foot, and the rail keeps its
/// full height.
class ConsentClaim extends StatefulWidget {
  const ConsentClaim({super.key, required this.child});

  final Widget child;

  @override
  State<ConsentClaim> createState() => _ConsentClaimState();
}

class _ConsentClaimState extends State<ConsentClaim> {
  _ConsentSlot? _slot;
  AppAnalytics? _analytics;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_slot != null) {
      return;
    }
    final scope = context.getInheritedWidgetOfExactType<_ConsentScope>();
    _slot = scope?.slot;
    _analytics = scope?.analytics;
    // Tell the frame after this build: it is being built right now.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _slot?.claim();
        _claimed = true;
      }
    });
  }

  bool _claimed = false;

  @override
  void dispose() {
    if (_claimed) {
      _slot?.release();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final analytics = _analytics;
    if (analytics == null) {
      return widget.child;
    }
    return ListenableBuilder(
      listenable: analytics,
      builder: (context, _) {
        final asking =
            analytics.choice == AnalyticsChoice.unknown &&
            MediaQuery.viewInsetsOf(context).bottom == 0;
        return Column(
          children: [
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: asking,
                child: widget.child,
              ),
            ),
            if (asking) ConsentBanner(analytics: analytics),
          ],
        );
      },
    );
  }
}
