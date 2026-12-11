import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/app_services.dart';
import '../services/game_state.dart';
import '../services/purchases.dart';
import '../theme/game_theme.dart';
import '../widgets/chunky_button.dart';
import '../widgets/game_panel.dart';
import '../widgets/potion_backdrop.dart';

/// Shop tabs: Coins, Remove Ads, Starter Pack, Themes + Restore Purchases.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppServices.instance;
    final s = Strings.of(context, eastern: app.settings.easternDigits);
    final t = GameThemeData.byId(app.settings.selectedTheme);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            s.t('shop'),
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          actions: [
            ListenableBuilder(
              listenable: app.game,
              builder: (context, _) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GamePanel(
                  theme: t,
                  radius: 24,
                  depth: 2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.monetization_on_rounded,
                          color: t.gold, size: 18),
                      const SizedBox(width: 5),
                      Text(
                        s.number(app.game.coins),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: t.gold,
            labelColor: Colors.white,
            unselectedLabelColor: t.textMuted,
            tabs: [
              Tab(text: s.t('shopCoins')),
              Tab(text: s.t('shopRemoveAds')),
              Tab(text: s.t('shopStarter')),
              Tab(text: s.t('shopThemes')),
            ],
          ),
        ),
        body: PotionBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: TabBarView(
                    children: [
                      _CoinsTab(strings: s, theme: t),
                      _RemoveAdsTab(strings: s, theme: t),
                      _StarterTab(strings: s, theme: t),
                      _ThemesTab(strings: s),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ChunkyButton(
                    label: s.t('restorePurchases'),
                    color: const Color(0xFF4F5D75),
                    onPressed: () => app.purchases.restore(),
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

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.title,
    required this.detail,
    required this.icon,
    required this.productId,
    required this.theme,
    this.owned = false,
  });

  final String title;
  final String detail;
  final IconData icon;
  final String productId;
  final GameThemeData theme;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    final purchases = AppServices.instance.purchases;
    final price = purchases.priceOf(productId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GamePanel(
        theme: theme,
        radius: 20,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.gold.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: theme.gold, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        detail,
                        style: TextStyle(color: theme.textMuted, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ChunkyButton(
              label: owned ? '✓' : (price ?? '—'),
              color: theme.accent,
              onPressed: owned || price == null
                  ? null
                  : () => purchases.buy(productId),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoinsTab extends StatelessWidget {
  const _CoinsTab({required this.strings, required this.theme});
  final Strings strings;
  final GameThemeData theme;

  @override
  Widget build(BuildContext context) {
    final purchases = AppServices.instance.purchases;
    final hasAnyPrice = ProductIds.all.any((id) => purchases.priceOf(id) != null);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!hasAnyPrice) _StoreInfoBanner(text: strings.t('storeNotConfigured'), theme: theme),
        _ProductCard(
          title: strings.t('shopCoins'),
          detail: '500',
          icon: Icons.monetization_on_rounded,
          productId: ProductIds.coinsSmall,
          theme: theme,
        ),
        _ProductCard(
          title: strings.t('shopCoins'),
          detail: '1200',
          icon: Icons.savings_rounded,
          productId: ProductIds.coinsMedium,
          theme: theme,
        ),
        _ProductCard(
          title: strings.t('shopCoins'),
          detail: '3000',
          icon: Icons.workspace_premium_rounded,
          productId: ProductIds.coinsLarge,
          theme: theme,
        ),
      ],
    );
  }
}

class _RemoveAdsTab extends StatelessWidget {
  const _RemoveAdsTab({required this.strings, required this.theme});
  final Strings strings;
  final GameThemeData theme;

  @override
  Widget build(BuildContext context) {
    final purchases = AppServices.instance.purchases;
    final hasAnyPrice = ProductIds.all.any((id) => purchases.priceOf(id) != null);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!hasAnyPrice) _StoreInfoBanner(text: strings.t('storeNotConfigured'), theme: theme),
        _ProductCard(
          title: strings.t('shopRemoveAds'),
          detail: strings.t('shopRemoveAds'),
          icon: Icons.block_rounded,
          productId: ProductIds.removeAds,
          theme: theme,
          owned: purchases.removeAdsOwned,
        ),
      ],
    );
  }
}

class _StarterTab extends StatelessWidget {
  const _StarterTab({required this.strings, required this.theme});
  final Strings strings;
  final GameThemeData theme;

  @override
  Widget build(BuildContext context) {
    final purchases = AppServices.instance.purchases;
    final hasAnyPrice = ProductIds.all.any((id) => purchases.priceOf(id) != null);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!hasAnyPrice) _StoreInfoBanner(text: strings.t('storeNotConfigured'), theme: theme),
        _ProductCard(
          title: strings.t('shopStarter'),
          detail: '1000 + Crystal Grotto',
          icon: Icons.auto_awesome_rounded,
          productId: ProductIds.starterPack,
          theme: theme,
        ),
      ],
    );
  }
}

/// Themes change colors and world props without changing game rules.
class _StoreInfoBanner extends StatelessWidget {
  const _StoreInfoBanner({required this.text, required this.theme});
  final String text;
  final GameThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GamePanel(
        theme: theme,
        depth: 2,
        borderColor: theme.gold.withValues(alpha: 0.5),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: theme.gold, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: theme.textMuted, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemesTab extends StatefulWidget {
  const _ThemesTab({required this.strings});
  final Strings strings;

  @override
  State<_ThemesTab> createState() => _ThemesTabState();
}

class _ThemesTabState extends State<_ThemesTab> {
  Future<void> _unlock(String id) async {
    final app = AppServices.instance;
    final ok = await app.game.unlockThemeWithCoins(id);
    if (!mounted) return;
    if (ok) {
      app.settings.update(selectedTheme: id);
      await app.settings.save();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.strings.t('costCoins',
            args: {'n': GameState.themeCost})),
      ));
    }
  }

  Future<void> _equip(String id) async {
    final settings = AppServices.instance.settings;
    settings.update(selectedTheme: id);
    await settings.save();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppServices.instance;
    final game = app.game;
    final settings = app.settings;

    return ListenableBuilder(
      listenable: Listenable.merge([game, settings]),
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final themeData in GameThemeData.all)
            Builder(builder: (context) {
              final owned = game.ownsTheme(themeData.id);
              final active = settings.selectedTheme == themeData.id;
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: themeData.backgroundGradient,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active ? themeData.gold : themeData.panelBorder,
                    width: active ? 2.4 : 1.4,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [themeData.accent, themeData.accentSecondary],
                        ),
                        border: Border.all(color: Colors.white54),
                      ),
                      child: Icon(
                        active
                            ? Icons.check_rounded
                            : (owned
                                ? Icons.palette_rounded
                                : Icons.lock_rounded),
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            themeData.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                          Text(
                            owned
                                ? themeData.subtitle
                                : widget.strings.t('costCoins',
                                    args: {'n': GameState.themeCost}),
                            style: TextStyle(
                                color: themeData.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 108,
                      child: ChunkyButton(
                        minHeight: 44,
                        label: active
                            ? widget.strings.t('equipped')
                            : (owned
                                ? widget.strings.t('equip')
                                : '${GameState.themeCost}'),
                        color: active ? themeData.gold : themeData.accent,
                        onPressed: active
                            ? null
                            : (owned
                                ? () => _equip(themeData.id)
                                : () => _unlock(themeData.id)),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
