import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api_service.dart';
import 'auth_page.dart';
import 'estruturas/arvore_cadastro.dart';
import 'estruturas/pilha_buscas.dart';
import 'found_item_page.dart';
import 'home_feed_page.dart';
import 'itens_perfil_repository.dart';
import 'lost_item_page.dart';
import 'search_page.dart';
import 'notifications_page.dart';
import 'profile_page.dart';

const Color _blue = Color(0xFF2563EB);
const Color _ink = Color(0xFF15233B);
const Color _muted = Color(0xFF8192AE);
const Color _pageBackground = Color(0xFFF5F8FC);
const double _donutGap = 0.035;

// Opções do formulário de publicação. Os gráficos do dashboard usam os dados
// reais da API (GET /itens/estatisticas).
const List<String> _locationOptions = [
  'Bloco A',
  'Bloco B',
  'Biblioteca',
  'RU',
  'Lab',
];
const List<Color> _categoryPalette = [
  Color(0xFF2563EB),
  Color(0xFF5C9BFF),
  Color(0xFF8FBCFF),
  Color(0xFFBED9FF),
];

int _totalCategoryItems(List<_CategoryData> categories) =>
    categories.fold(0, (total, category) => total + category.count);

class HomePage extends StatefulWidget {
  final String userEmail;

  const HomePage({super.key, required this.userEmail});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ApiService _api = ApiService();
  final PilhaBuscas _historicoBuscas = PilhaBuscas();
  final ItensPerfilViewModel _itens = ItensPerfilViewModel();
  int _selectedNavigationIndex = 0;
  int _feedRefresh = 0;
  int _unreadNotificationCount = 0;
  String _selectedPeriod = '30d';
  ApiStats? _stats;
  bool _statsLoading = true;
  String? _statsError;
  int _statsRequestId = 0;

  @override
  void initState() {
    super.initState();
    _loadStats(showSpinner: false);
    _loadUnreadNotificationCount();
    _itens.carregarSalvos();
  }

  @override
  void dispose() {
    _itens.dispose();
    super.dispose();
  }

  Future<void> _loadStats({bool showSpinner = true}) async {
    final requestId = ++_statsRequestId;
    if (showSpinner) {
      setState(() {
        _statsLoading = true;
        _statsError = null;
      });
    }
    try {
      final stats = await _api.fetchStats(periodo: _selectedPeriod);
      if (!mounted || requestId != _statsRequestId) return;
      setState(() {
        _stats = stats;
        _statsLoading = false;
        _statsError = null;
      });
    } on ApiException catch (e) {
      if (!mounted || requestId != _statsRequestId) return;
      setState(() {
        _statsError = e.message;
        _statsLoading = false;
      });
    }
  }

  Future<void> _loadUnreadNotificationCount() async {
    try {
      final count = await _api.fetchUnreadNotificationCount();
      if (!mounted) return;
      setState(() => _unreadNotificationCount = count);
    } on ApiException {
      // A tela de notificações mostrará o erro caso a API não esteja disponível.
    }
  }

  Future<void> _showAddItemModal() async {
    final published = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _AddItemSheet(equipe: _api.isEquipe),
    );
    if (published != true || !mounted) return;
    setState(() => _feedRefresh++);
    _loadStats();
  }

  Future<void> _openProfile({bool abrirReivindicacoes = false}) async {
    _itens.carregarMeus();
    final destino = await Navigator.push<int>(
      context,
      MaterialPageRoute<int>(
        builder: (profileContext) => ProfilePage(
          onLogout: _logout,
          abrirReivindicacoes: abrirReivindicacoes,
          itens: _itens,
          onDashboard: () => Navigator.pop(profileContext, 4),
          navegacao: _DashboardNavigation(
            selectedIndex: 0,
            unreadCount: _unreadNotificationCount,
            onSelect: (index) => Navigator.pop(profileContext, index),
            onPublish: () => Navigator.pop(profileContext, 2),
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (destino != null) {
      _selectNavigationItem(destino);
    } else {
      setState(() {});
    }
  }

  void _logout() {
    _api.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (context) => const AuthPage()),
      (route) => false,
    );
  }

  void _selectNavigationItem(int index) {
    if (index == 2) {
      _showAddItemModal();
      return;
    }

    if (index == 0 || index == 1 || index == 3 || index == 4) {
      setState(() => _selectedNavigationIndex = index);
      if (index == 4) {
        _loadStats();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: SafeArea(
        bottom: false,
        child: switch (_selectedNavigationIndex) {
          1 => SearchPage(historico: _historicoBuscas),
          3 => NotificationsPage(
              onOpenClaims: () => _openProfile(abrirReivindicacoes: true),
              onUnreadCountChanged: (count) {
                if (mounted && count != _unreadNotificationCount) {
                  setState(() => _unreadNotificationCount = count);
                }
              },
            ),
          4 => _buildDashboard(),
          _ => HomeFeedPage(
            key: ValueKey(_feedRefresh),
            itens: _itens,
            onProfile: _openProfile,
          ),
        },
      ),
      bottomNavigationBar: _DashboardNavigation(
        selectedIndex: _selectedNavigationIndex,
        unreadCount: _unreadNotificationCount,
        onSelect: _selectNavigationItem,
        onPublish: _showAddItemModal,
      ),
    );
  }

  Widget _buildDashboard() {
    final recentItems = _statsLoading || _statsError != null
        ? const <ApiRecentItem>[]
        : _stats?.itensRecentes ?? const <ApiRecentItem>[];
    return Column(
      children: [
        _DashboardHeader(
          selectedPeriod: _selectedPeriod,
          onPeriodChanged: (period) {
            if (period == _selectedPeriod) return;
            setState(() => _selectedPeriod = period);
            _loadStats();
          },
          onLogout: _logout,
          onProfile: _openProfile,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
            child: Column(
              children: [
                _buildStatsSection(),
                if (recentItems.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _RecentItemsCard(items: recentItems),
                ],
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsSection() {
    if (_statsLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final stats = _stats;
    if (_statsError != null || stats == null) {
      return _DashboardCard(
        child: Column(
          children: [
            Text(
              _statsError ?? 'Não foi possível carregar as estatísticas.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            TextButton(
              onPressed: _loadStats,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    final categories = [
      for (var i = 0; i < stats.categorias.length; i++)
        _CategoryData(
          stats.categorias[i].nome,
          stats.categorias[i].total,
          _categoryPalette[i % _categoryPalette.length],
        ),
    ];
    final locations = stats.locais
        .take(5)
        .map((l) => _LocationData(l.nome, l.perdidos, l.encontrados))
        .toList();

    return Column(
      children: [
        _StatisticsCards(
          lostTotal: stats.perdidos,
          foundTotal: stats.encontrados,
        ),
        const SizedBox(height: 14),
        if (stats.perdidos + stats.encontrados == 0)
          const _DashboardCard(
            child: Center(
              child: Text(
                'Nenhum item publicado neste período.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ),
          )
        else ...[
          _DistributionCard(categories: categories),
          const SizedBox(height: 14),
          _LocationsCard(locations: locations),
        ],
      ],
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final String selectedPeriod;
  final ValueChanged<String> onPeriodChanged;
  final VoidCallback onLogout;
  final VoidCallback onProfile;

  const _DashboardHeader({
    required this.selectedPeriod,
    required this.onPeriodChanged,
    required this.onLogout,
    required this.onProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(22, 17, 18, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Estatísticas do\ncampus',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 17,
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _PeriodSelector(
                selectedPeriod: selectedPeriod,
                onChanged: onPeriodChanged,
              ),
            ],
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'UnDF · Setembro 2026',
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ),
              SizedBox(
                height: 28,
                width: 28,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  tooltip: 'Opções da conta',
                  icon: const Icon(Icons.more_horiz, color: _muted, size: 20),
                  onSelected: (value) {
                    if (value == 'profile') onProfile();
                    if (value == 'logout') onLogout();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'profile',
                      child: Text('Meu perfil'),
                    ),
                    PopupMenuItem(
                      value: 'logout',
                      child: Text('Sair da conta'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final String selectedPeriod;
  final ValueChanged<String> onChanged;

  const _PeriodSelector({
    required this.selectedPeriod,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ['7d', '30d', '90d'].map((period) {
          final selected = selectedPeriod == period;
          return GestureDetector(
            onTap: () => onChanged(period),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? _blue : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                period,
                style: TextStyle(
                  color: selected ? Colors.white : _ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatisticsCards extends StatelessWidget {
  final int lostTotal;
  final int foundTotal;

  const _StatisticsCards({required this.lostTotal, required this.foundTotal});

  @override
  Widget build(BuildContext context) {
    final recoveryRate = lostTotal == 0
        ? 0
        : (foundTotal / lostTotal * 100).round();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatisticCard(
              title: 'Itens perdidos',
              value: '$lostTotal',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatisticCard(
              title: 'Itens\n encontrados',
              value: '$foundTotal',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatisticCard(
              title: 'Taxa de\nrecuperação',
              value: '$recoveryRate%',
              note: 'Encontrados ÷ perdidos',
              highlighted: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatisticCard extends StatelessWidget {
  final String title;
  final String value;
  final String? note;
  final bool highlighted;

  const _StatisticCard({
    required this.title,
    required this.value,
    this.note,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = highlighted ? Colors.white : _ink;
    return Container(
      constraints: const BoxConstraints(minHeight: 121),
      padding: const EdgeInsets.fromLTRB(12, 12, 9, 10),
      decoration: BoxDecoration(
        color: highlighted ? _blue : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: highlighted ? null : Border.all(color: const Color(0xFFE9EEF5)),
        boxShadow: highlighted
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF172B4D).withValues(alpha: 0.06),
                  blurRadius: 3,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: highlighted ? const Color(0xFFDCE8FF) : _muted,
              fontSize: 9.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: foreground,
              fontSize: 21,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (note case final label?) ...[
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 9.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DistributionCard extends StatefulWidget {
  final List<_CategoryData> categories;

  const _DistributionCard({required this.categories});

  @override
  State<_DistributionCard> createState() => _DistributionCardState();
}

class _DistributionCardState extends State<_DistributionCard> {
  int? _selectedCategory;

  void _selectCategory(int? index) {
    setState(() {
      _selectedCategory = _selectedCategory == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.categories;
    final selectedCategory = _selectedCategory == null
        ? null
        : categories[_selectedCategory!];
    return _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(
            title: 'Distribuição dos itens perdidos',
            trailing: '${_totalCategoryItems(categories)} itens',
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 125,
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: LayoutBuilder(
                    builder: (context, constraints) => GestureDetector(
                      key: const ValueKey('distribution-donut'),
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) {
                        final size = constraints.biggest;
                        final localPosition = details.localPosition;
                        final center = Offset(size.width / 2, size.height / 2);
                        final side = math.min(size.width, size.height) * 0.82;
                        final radius = (localPosition - center).distance;
                        final ringWidth = side * 0.22;
                        if (radius < side / 2 - ringWidth / 2 ||
                            radius > side / 2 + ringWidth / 2) {
                          _selectCategory(null);
                          return;
                        }

                        var angle = math.atan2(
                          localPosition.dy - center.dy,
                          localPosition.dx - center.dx,
                        );
                        angle =
                            (angle + math.pi / 2 + math.pi * 2) % (math.pi * 2);
                        var start = 0.0;
                        final total = categories.fold<int>(
                          0,
                          (sum, category) => sum + category.count,
                        );
                        if (total == 0) {
                          _selectCategory(null);
                          return;
                        }
                        for (
                          var index = 0;
                          index < categories.length;
                          index++
                        ) {
                          final availableAngle =
                              math.pi * 2 - _donutGap * categories.length;
                          final sweep =
                              categories[index].count / total * availableAngle;
                          if (angle >= start && angle <= start + sweep) {
                            _selectCategory(index);
                            return;
                          }
                          start += sweep + _donutGap;
                        }
                        _selectCategory(null);
                      },
                      child: SizedBox.expand(
                        child: CustomPaint(
                          painter: _DonutChartPainter(
                            values: categories
                                .map((category) => category.count.toDouble())
                                .toList(),
                            colors: categories
                                .map((category) => category.color)
                                .toList(),
                            selectedIndex: _selectedCategory,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${selectedCategory?.count ?? _totalCategoryItems(categories)}',
                                  style: const TextStyle(
                                    color: _ink,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  selectedCategory?.name ?? 'itens',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 7,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 6,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: categories.asMap().entries.map((entry) {
                      final category = entry.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: InkWell(
                          onTap: () => _selectCategory(entry.key),
                          borderRadius: BorderRadius.circular(8),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: category.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  category.name,
                                  style: const TextStyle(
                                    color: Color(0xFF52627D),
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                              Text(
                                '${category.count}',
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryData {
  final String name;
  final int count;
  final Color color;

  const _CategoryData(this.name, this.count, this.color);
}

class _LocationData {
  final String name;
  final int lost;
  final int found;

  const _LocationData(this.name, this.lost, this.found);
}

class _LocationsCard extends StatefulWidget {
  final List<_LocationData> locations;

  const _LocationsCard({required this.locations});

  @override
  State<_LocationsCard> createState() => _LocationsCardState();
}

class _LocationsCardState extends State<_LocationsCard> {
  int? _selectedLocation;

  @override
  Widget build(BuildContext context) {
    final locations = widget.locations;
    return _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Locais do Campus',
            style: TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            children: [
              _LegendDot(color: _blue, label: 'Perdidos'),
              SizedBox(width: 14),
              _LegendDot(color: Color(0xFFBED9FF), label: 'Encontrados'),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            key: const ValueKey('locations-chart'),
            height: 175,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  const left = 25.0;
                  const right = 3.0;
                  const top = 9.0;
                  const bottom = 25.0;
                  final chartWidth = constraints.maxWidth - left - right;
                  if (details.localPosition.dx < left ||
                      details.localPosition.dx > constraints.maxWidth - right ||
                      details.localPosition.dy < top ||
                      details.localPosition.dy >
                          constraints.maxHeight - bottom) {
                    setState(() => _selectedLocation = null);
                    return;
                  }
                  if (locations.isEmpty) {
                    setState(() => _selectedLocation = null);
                    return;
                  }
                  final groupWidth = chartWidth / locations.length;
                  final index = ((details.localPosition.dx - left) / groupWidth)
                      .floor()
                      .clamp(0, locations.length - 1)
                      .toInt();
                  setState(() {
                    _selectedLocation = _selectedLocation == index
                        ? null
                        : index;
                  });
                },
                child: Semantics(
                  key: const ValueKey('locations-chart-semantics'),
                  container: true,
                  label: _selectedLocation == null
                      ? ''
                      : '${locations[_selectedLocation!].name}: '
                            '${locations[_selectedLocation!].lost} '
                            'itens perdidos, '
                            '${locations[_selectedLocation!].found} '
                            'encontrados',
                  child: CustomPaint(
                    painter: _LocationsChartPainter(
                      selectedIndex: _selectedLocation,
                      locations: locations,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// TEMPORÁRIO: interface independente para ajustar dados durante demonstrações.
class _RecentItemsCard extends StatelessWidget {
  final List<ApiRecentItem> items;

  const _RecentItemsCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Itens recentes',
            style: TextStyle(
              color: _ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...items
              .take(3)
              .map(
                (item) => InkWell(
                  onTap: () => item.isFound
                      ? FoundItemPage.open(context, item.id)
                      : LostItemPage.open(context, item.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          color: _blue,
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${item.titulo} · ${item.local}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _ink, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final Widget child;

  const _DashboardCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF172B4D).withValues(alpha: 0.05),
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _CardHeading extends StatelessWidget {
  final String title;
  final String trailing;

  const _CardHeading({required this.title, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(trailing, style: const TextStyle(color: _muted, fontSize: 9)),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF63738F), fontSize: 9),
        ),
      ],
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final int? selectedIndex;

  _DonutChartPainter({
    required this.values,
    required this.colors,
    required this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height) * 0.82;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: side,
      height: side,
    );
    final total = values.fold<double>(0, (sum, value) => sum + value);
    var startAngle = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      final availableAngle = math.pi * 2 - _donutGap * values.length;
      final sweepAngle = values[index] / total * availableAngle;
      final isSelected = selectedIndex == index;
      final offset = isSelected
          ? Offset(
              math.cos(startAngle + sweepAngle / 2) * 5,
              math.sin(startAngle + sweepAngle / 2) * 5,
            )
          : Offset.zero;
      final sliceRect = rect.shift(offset);
      canvas.drawArc(
        sliceRect,
        startAngle,
        sweepAngle,
        false,
        Paint()
          ..color = selectedIndex == null || isSelected
              ? colors[index]
              : colors[index].withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = side * 0.22
          ..strokeCap = StrokeCap.butt,
      );
      startAngle += sweepAngle + _donutGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.colors != colors ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _LocationsChartPainter extends CustomPainter {
  final int? selectedIndex;
  final List<_LocationData> locations;

  const _LocationsChartPainter({
    required this.selectedIndex,
    required this.locations,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 25.0;
    const right = 3.0;
    const top = 9.0;
    const bottom = 25.0;
    if (locations.isEmpty) return;
    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;
    final maximumValue = locations.fold<int>(
      0,
      (maximum, location) =>
          math.max(maximum, math.max(location.lost, location.found)),
    );
    final chartMaximum = math.max(5, ((maximumValue + 4) ~/ 5) * 5);
    final gridPaint = Paint()
      ..color = const Color(0xFFEDF2F8)
      ..strokeWidth = 1;
    final labelStyle = TextStyle(
      color: _muted,
      fontSize: 7,
      fontFamily: 'Roboto',
    );

    for (var value = 0; value <= chartMaximum; value += chartMaximum ~/ 5) {
      final y = top + chartHeight - (value / chartMaximum) * chartHeight;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
      final text = TextPainter(
        text: TextSpan(text: '$value', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(0, y - text.height / 2));
    }

    final groupWidth = chartWidth / locations.length;
    final barWidth = math.min(13.0, groupWidth * 0.29);
    for (var index = 0; index < locations.length; index++) {
      final location = locations[index];
      final center = left + groupWidth * (index + 0.5);
      final lostHeight = location.lost / chartMaximum * chartHeight;
      final foundHeight = location.found / chartMaximum * chartHeight;
      final lostRect = Rect.fromLTWH(
        center - barWidth - 1,
        top + chartHeight - lostHeight,
        barWidth,
        lostHeight,
      );
      final foundRect = Rect.fromLTWH(
        center + 1,
        top + chartHeight - foundHeight,
        barWidth,
        foundHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          lostRect,
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        Paint()
          ..color = _blue.withValues(
            alpha: selectedIndex == null || index == selectedIndex ? 1 : 0.32,
          ),
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          foundRect,
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFFBED9FF).withValues(
            alpha: selectedIndex == null || index == selectedIndex ? 1 : 0.32,
          ),
      );
      final label = TextPainter(
        text: TextSpan(text: location.name, style: labelStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: groupWidth);
      label.paint(
        canvas,
        Offset(center - label.width / 2, top + chartHeight + 7),
      );

      if (index == selectedIndex) {
        final tooltipTextStyle = const TextStyle(
          fontSize: 7,
          fontFamily: 'Roboto',
          height: 1.3,
        );
        final lostText = TextPainter(
          text: TextSpan(
            text: 'Perdidos: ${location.lost}',
            style: tooltipTextStyle.copyWith(color: const Color(0xFFDC2626)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final foundText = TextPainter(
          text: TextSpan(
            text: 'Encontrados: ${location.found}',
            style: tooltipTextStyle.copyWith(color: _blue),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final tooltipWidth = math.max(lostText.width, foundText.width) + 10;
        const tooltipHeight = 24.0;
        final tooltipLeft = (center - tooltipWidth / 2)
            .clamp(0.0, size.width - tooltipWidth)
            .toDouble();
        final tooltipTop = math.max(
          0.0,
          top + chartHeight - math.max(lostHeight, foundHeight) - tooltipHeight,
        );
        final tooltipRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(tooltipLeft, tooltipTop, tooltipWidth, tooltipHeight),
          const Radius.circular(5),
        );
        canvas.drawRRect(
          tooltipRect,
          Paint()..color = Colors.white.withValues(alpha: 0.94),
        );
        lostText.paint(canvas, Offset(tooltipLeft + 5, tooltipTop + 3));
        foundText.paint(canvas, Offset(tooltipLeft + 5, tooltipTop + 13));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LocationsChartPainter oldDelegate) =>
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.locations != locations;
}

class _DashboardNavigation extends StatelessWidget {
  final int selectedIndex;
  final int unreadCount;
  final ValueChanged<int> onSelect;
  final VoidCallback onPublish;

  const _DashboardNavigation({
    required this.selectedIndex,
    required this.unreadCount,
    required this.onSelect,
    required this.onPublish,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70 + MediaQuery.of(context).padding.bottom,
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: const Color(0xFFE9EEF5))),
      ),
      child: Row(
        children: [
          Expanded(
            child: _NavigationItem(
              icon: Icons.home_outlined,
              label: 'Início',
              selected: selectedIndex == 0,
              onTap: () => onSelect(0),
            ),
          ),
          Expanded(
            child: _NavigationItem(
              icon: Icons.search,
              label: 'Buscar',
              selected: selectedIndex == 1,
              onTap: () => onSelect(1),
            ),
          ),
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: onPublish,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: _blue,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x332563EB),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 26),
                ),
              ),
            ),
          ),
          Expanded(
            child: _NavigationItem(
              icon: Icons.notifications_none_outlined,
              label: 'Notificações',
              selected: selectedIndex == 3,
              badgeCount: unreadCount,
              onTap: () => onSelect(3),
            ),
          ),
          Expanded(
            child: _NavigationItem(
              icon: Icons.bar_chart_rounded,
              label: 'Dashboard',
              selected: selectedIndex == 4,
              onTap: () => onSelect(4),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback? onTap;

  const _NavigationItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.badgeCount = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? _blue : _muted;
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: 21, color: color),
              if (badgeCount > 0)
                Positioned(
                  right: -9,
                  top: -6,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 8,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddItemSheet extends StatefulWidget {
  final bool equipe;

  const _AddItemSheet({required this.equipe});

  @override
  State<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<_AddItemSheet> {
  final ApiService _api = ApiService();
  final ArvoreCadastro _arvoreCadastro = const ArvoreCadastro();
  final ImagePicker _imagePicker = ImagePicker();
  final List<XFile> _images = [];
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  static const _privateLabels = {
    'marca': 'Marca',
    'cor': 'Cor',
    'formato': 'Formato',
    'sinaisParticulares': 'Sinais particulares',
  };
  final _privateFields = {
    for (final name in _privateLabels.keys) name: TextEditingController(),
  };
  late String _type = widget.equipe ? 'ENCONTRADO' : 'PERDIDO';
  bool get _isFound => _type == 'ENCONTRADO';
  String? _location;
  String? _category;
  bool _saving = false;
  bool _pickingImages = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    for (final controller in _privateFields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Future<void> _pickImages() async {
    if (_images.length >= 5) {
      setState(() => _error = 'Você pode anexar no máximo 5 fotos por item.');
      return;
    }

    setState(() => _pickingImages = true);
    try {
      final selected = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
      if (!mounted || selected.isEmpty) return;

      final remaining = 5 - _images.length;
      final accepted = <XFile>[];
      String? error;
      for (final image in selected) {
        if (accepted.length >= remaining) break;
        final name = image.name.toLowerCase();
        final isSupported = name.endsWith('.jpg') ||
            name.endsWith('.jpeg') || name.endsWith('.png');
        if (!isSupported) {
          error = 'Use somente imagens JPG ou PNG.';
          continue;
        }
        if (await image.length() > 10 * 1024 * 1024) {
          error = 'Cada foto deve ter no máximo 10 MB.';
          continue;
        }
        accepted.add(image);
      }

      if (!mounted) return;
      setState(() {
        _images.addAll(accepted);
        _error = error;
        if (selected.length > remaining) {
          _error = 'O limite é de 5 fotos por publicação.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Não foi possível selecionar as fotos. Tente novamente.');
    } finally {
      if (mounted) setState(() => _pickingImages = false);
    }
  }

  void _removeImage(int index) {
    setState(() => _images.removeAt(index));
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final category = _category;
    if (title.isEmpty || _location == null || category == null) {
      setState(() => _error = 'Informe o título, o local e a categoria.');
      return;
    }
    if (!_arvoreCadastro.tiposPara(category, equipe: widget.equipe).contains(_type)) {
      setState(() => _error = 'Escolha um tipo de publicação para a categoria.');
      return;
    }
    if (description.length > 280) {
      setState(() => _error = 'A descrição deve ter até 280 caracteres.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _api.createItem(
        tipo: _type,
        titulo: title,
        descricao: description,
        local: _location!,
        categoria: category,
        imagens: _images,
        caracteristicas: _isFound
            ? {
                for (final field in _privateFields.entries)
                  if (field.value.text.trim().isNotEmpty) field.key: field.value.text.trim(),
              }
            : const {},
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tipos = _arvoreCadastro.tiposPara(_category, equipe: widget.equipe);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isFound ? 'Registrar achado' : 'Cadastrar item perdido',
              style: const TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: _fieldDecoration('Categoria'),
              items: _arvoreCadastro.categorias
                  .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                  .toList(),
              onChanged: _saving ? null : (value) => setState(() => _category = value),
            ),
            const SizedBox(height: 12),
            if (tipos.length > 1) ...[
              SegmentedButton<String>(
                segments: [
                  for (final tipo in tipos)
                    ButtonSegment(
                      value: tipo,
                      label: Text(tipo == 'ENCONTRADO' ? 'Achei' : 'Perdi'),
                    ),
                ],
                selected: {_type},
                onSelectionChanged: _saving || _pickingImages
                    ? null
                    : (selection) {
                        if (selection.first == _type) return;
                        setState(() {
                          _type = selection.first;
                          _images.clear();
                          _error = null;
                        });
                      },
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: _fieldDecoration(_isFound ? 'Título público (ex.: Mochila)' : 'Título (ex.: Mochila preta)'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _location,
              decoration: _fieldDecoration('Local'),
              items: _locationOptions
                  .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                  .toList(),
              onChanged: (value) => setState(() => _location = value),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              maxLength: 280,
              textCapitalization: TextCapitalization.sentences,
              decoration: _fieldDecoration(_isFound ? 'Descrição pública genérica (opcional)' : 'Descrição (opcional)'),
            ),
            if (_isFound) ...[
              const SizedBox(height: 12),
              const Text('Características privadas', style: TextStyle(fontWeight: FontWeight.w700)),
              for (final field in _privateLabels.entries) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _privateFields[field.key],
                  decoration: _fieldDecoration(field.value),
                ),
              ],
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isFound ? 'Fotos privadas do achado' : 'Fotos do item',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${_images.length}/5',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Anexe até 5 fotos em JPG ou PNG (máx. 10 MB por foto).',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saving || _pickingImages || _images.length >= 5 ? null : _pickImages,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Adicionar fotos da galeria'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _blue,
                side: const BorderSide(color: Color(0xFFB7CCF5)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            if (_images.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 94,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 9),
                  itemBuilder: (context, index) => _SelectedItemImage(
                    image: _images[index],
                    onRemove: _saving ? null : () => _removeImage(index),
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFE34D59), fontSize: 12),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving || _pickingImages ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isFound ? 'Registrar achado' : 'Publicar item'),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}


class _SelectedItemImage extends StatefulWidget {
  final XFile image;
  final VoidCallback? onRemove;

  const _SelectedItemImage({required this.image, required this.onRemove});

  @override
  State<_SelectedItemImage> createState() => _SelectedItemImageState();
}

class _SelectedItemImageState extends State<_SelectedItemImage> {
  late Future<Uint8List> _imageBytes;

  @override
  void initState() {
    super.initState();
    _imageBytes = widget.image.readAsBytes();
  }

  @override
  void didUpdateWidget(covariant _SelectedItemImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image.path != widget.image.path) {
      _imageBytes = widget.image.readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 94,
      height: 94,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox.expand(
              child: FutureBuilder<Uint8List>(
                future: _imageBytes,
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    return Image.memory(snapshot.data!, fit: BoxFit.cover);
                  }
                  return Container(
                    color: const Color(0xFFEAF0F8),
                    alignment: Alignment.center,
                    child: const Icon(Icons.image_outlined, color: _muted),
                  );
                },
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: Colors.black.withValues(alpha: 0.65),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, color: Colors.white, size: 15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
