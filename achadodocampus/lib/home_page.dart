import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_database.dart';
import 'auth_page.dart';

const Color _blue = Color(0xFF2563EB);
const Color _ink = Color(0xFF15233B);
const Color _muted = Color(0xFF8192AE);
const Color _pageBackground = Color(0xFFF5F8FC);
const double _donutGap = 0.035;

class HomePage extends StatefulWidget {
  final String userEmail;

  const HomePage({super.key, required this.userEmail});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AppDatabase _db = AppDatabase();
  final TextEditingController _itemController = TextEditingController();
  String _selectedPeriod = '30d';

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  void _addNewItem() {
    final item = _itemController.text.trim();
    if (item.isEmpty) return;

    _db.addItem(widget.userEmail, item);
    _itemController.clear();
    Navigator.pop(context);
    setState(() {});
  }

  void _showAddItemModal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Cadastrar item perdido/achado',
              style: TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _itemController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Descreva o item e o local...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _addNewItem,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Publicar item'),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _logout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (context) => const AuthPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _DashboardHeader(
              selectedPeriod: _selectedPeriod,
              onPeriodChanged: (period) {
                setState(() => _selectedPeriod = period);
              },
              onLogout: _logout,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
                child: Column(
                  children: [
                    const _StatisticsCards(),
                    const SizedBox(height: 14),
                    const _DistributionCard(),
                    const SizedBox(height: 14),
                    const _LocationsCard(),
                    if (_db.getItems(widget.userEmail).isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _RecentItemsCard(items: _db.getItems(widget.userEmail)),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _DashboardNavigation(onPublish: _showAddItemModal),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final String selectedPeriod;
  final ValueChanged<String> onPeriodChanged;
  final VoidCallback onLogout;

  const _DashboardHeader({
    required this.selectedPeriod,
    required this.onPeriodChanged,
    required this.onLogout,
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
                    if (value == 'logout') onLogout();
                  },
                  itemBuilder: (context) => const [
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
  const _StatisticsCards();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(
          child: _StatisticCard(
            title: 'Itens perdidos',
            value: '74',
            note: '+12% no\nperíodo',
            noteColor: Color(0xFFDC2626),
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _StatisticCard(
            title: 'Itens\n encontrados',
            value: '52',
            note: '+8% no\nperíodo',
            noteColor: Color(0xFF059669),
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _StatisticCard(
            title: 'Taxa de\nrecuperação',
            value: '70%',
            note: 'de itens\nencerrados',
            highlighted: true,
          ),
        ),
      ],
    );
  }
}

class _StatisticCard extends StatelessWidget {
  final String title;
  final String value;
  final String note;
  final Color noteColor;
  final bool highlighted;

  const _StatisticCard({
    required this.title,
    required this.value,
    required this.note,
    this.noteColor = const Color(0xFFFFFFFF),
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = highlighted ? Colors.white : _ink;
    return Container(
      height: 121,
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
          const SizedBox(height: 4),
          Text(
            note,
            style: TextStyle(
              color: highlighted ? Colors.white : noteColor,
              fontSize: 9.5,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _DistributionCard extends StatefulWidget {
  const _DistributionCard();

  @override
  State<_DistributionCard> createState() => _DistributionCardState();
}

class _DistributionCardState extends State<_DistributionCard> {
  static const List<_CategoryData> _categories = [
    _CategoryData('Eletrônicos', 25, Color(0xFF2563EB)),
    _CategoryData('Documentos', 16, Color(0xFF5C9BFF)),
    _CategoryData('Vestuário', 13, Color(0xFF8FBCFF)),
    _CategoryData('Outros', 20, Color(0xFFBED9FF)),
  ];

  int? _selectedCategory;

  void _selectCategory(int? index) {
    setState(() {
      _selectedCategory = _selectedCategory == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCategory = _selectedCategory == null
        ? null
        : _categories[_selectedCategory!];
    return _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(
            title: 'Distribuição dos itens perdidos',
            trailing: '74 itens',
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
                        final total = _categories.fold<int>(
                          0,
                          (sum, category) => sum + category.count,
                        );
                        for (
                          var index = 0;
                          index < _categories.length;
                          index++
                        ) {
                          final availableAngle =
                              math.pi * 2 - _donutGap * _categories.length;
                          final sweep =
                              _categories[index].count / total * availableAngle;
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
                            values: _categories
                                .map((category) => category.count.toDouble())
                                .toList(),
                            colors: _categories
                                .map((category) => category.color)
                                .toList(),
                            selectedIndex: _selectedCategory,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${selectedCategory?.count ?? 74}',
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
                    children: _categories.asMap().entries.map((entry) {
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

class _LocationsCard extends StatefulWidget {
  const _LocationsCard();

  @override
  State<_LocationsCard> createState() => _LocationsCardState();
}

class _LocationsCardState extends State<_LocationsCard> {
  int? _selectedLocation;

  @override
  Widget build(BuildContext context) {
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
                  final groupWidth =
                      chartWidth / _LocationsChartPainter.locationLabels.length;
                  final index = ((details.localPosition.dx - left) / groupWidth)
                      .floor()
                      .clamp(
                        0,
                        _LocationsChartPainter.locationLabels.length - 1,
                      )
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
                      : '${_LocationsChartPainter.locationLabels[_selectedLocation!]}: '
                            '${_LocationsChartPainter.lostValues[_selectedLocation!]} '
                            'itens perdidos, '
                            '${_LocationsChartPainter.foundValues[_selectedLocation!]} '
                            'encontrados',
                  child: CustomPaint(
                    painter: _LocationsChartPainter(
                      selectedIndex: _selectedLocation,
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

class _RecentItemsCard extends StatelessWidget {
  final List<String> items;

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
                (item) => Padding(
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
                          item,
                          style: const TextStyle(color: _ink, fontSize: 11),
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

  const _LocationsChartPainter({required this.selectedIndex});

  static const List<int> lostValues = [18, 14, 22, 9, 11];
  static const List<int> foundValues = [12, 10, 15, 7, 8];
  static const List<String> locationLabels = [
    'Bloco A',
    'Bloco B',
    'Biblioteca',
    'RU',
    'Lab',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const left = 25.0;
    const right = 3.0;
    const top = 9.0;
    const bottom = 25.0;
    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;
    final gridPaint = Paint()
      ..color = const Color(0xFFEDF2F8)
      ..strokeWidth = 1;
    final labelStyle = TextStyle(
      color: _muted,
      fontSize: 7,
      fontFamily: 'Roboto',
    );

    for (var value = 0; value <= 25; value += 5) {
      final y = top + chartHeight - (value / 25) * chartHeight;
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

    final groupWidth = chartWidth / locationLabels.length;
    final barWidth = math.min(13.0, groupWidth * 0.29);
    for (var index = 0; index < locationLabels.length; index++) {
      final center = left + groupWidth * (index + 0.5);
      final lostHeight = lostValues[index] / 25 * chartHeight;
      final foundHeight = foundValues[index] / 25 * chartHeight;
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
        text: TextSpan(text: locationLabels[index], style: labelStyle),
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
            text: 'Perdidos: ${lostValues[index]}',
            style: tooltipTextStyle.copyWith(color: const Color(0xFFDC2626)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final foundText = TextPainter(
          text: TextSpan(
            text: 'Encontrados: ${foundValues[index]}',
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
      oldDelegate.selectedIndex != selectedIndex;
}

class _DashboardNavigation extends StatelessWidget {
  final VoidCallback onPublish;

  const _DashboardNavigation({required this.onPublish});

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
          const Expanded(
            child: _NavigationItem(icon: Icons.home_outlined, label: 'Início'),
          ),
          const Expanded(
            child: _NavigationItem(icon: Icons.search, label: 'Buscar'),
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
          const Expanded(
            child: _NavigationItem(
              icon: Icons.notifications_none_outlined,
              label: 'Notificações',
            ),
          ),
          const Expanded(
            child: _NavigationItem(
              icon: Icons.bar_chart_rounded,
              label: 'Dashboard',
              selected: true,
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

  const _NavigationItem({
    required this.icon,
    required this.label,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? _blue : _muted;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 21, color: color),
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
    );
  }
}
