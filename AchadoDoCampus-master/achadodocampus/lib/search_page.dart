import 'package:flutter/material.dart';

const Color _searchBlue = Color(0xFF2563EB);
const Color _searchInk = Color(0xFF15233B);
const Color _searchMuted = Color(0xFF8192AE);

enum _SearchFilter { all, lost, found }

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _recentSearches = [
    'Mochila preta',
    'Óculos de grau armação azul',
    'Caderno de cálculo',
    'Chaves com chaveiro urso',
  ];
  String _query = '';
  _SearchFilter _filter = _SearchFilter.all;

  List<_SearchItem> get _filteredItems {
    final normalizedQuery = _query.trim().toLowerCase();
    return _searchItems.where((item) {
      final matchesQuery =
          normalizedQuery.isEmpty ||
          '${item.title} ${item.location}'.toLowerCase().contains(
            normalizedQuery,
          );
      final matchesFilter =
          _filter == _SearchFilter.all ||
          (_filter == _SearchFilter.lost && item.isLost) ||
          (_filter == _SearchFilter.found && !item.isLost);
      return matchesQuery && matchesFilter;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectRecentSearch(String query) {
    _searchController.text = query;
    setState(() => _query = query);
  }

  void _submitSearch(String query) {
    final value = query.trim();
    if (value.isEmpty) return;

    setState(() {
      _query = value;
      _recentSearches.remove(value);
      _recentSearches.insert(0, value);
      if (_recentSearches.length > 4) {
        _recentSearches.removeLast();
      }
    });
  }

  void _clearRecentSearches() {
    _searchController.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _recentSearches.clear();
      _query = '';
      _filter = _SearchFilter.all;
    });
  }

  Future<void> _openFilters() async {
    final selectedFilter = await showModalBottomSheet<_SearchFilter>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => _SearchFilterSheet(initialFilter: _filter),
    );

    if (!mounted || selectedFilter == null) return;
    setState(() => _filter = selectedFilter);
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _buildSearchField(),
              if (_recentSearches.isNotEmpty) ...[
                const SizedBox(height: 22),
                _buildRecentSearches(),
              ],
              const SizedBox(height: 22),
              _buildRecentItemsHeader(items.length),
              const SizedBox(height: 10),
              if (items.isEmpty)
                const _EmptySearchResults()
              else
                _buildItemsGrid(items),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Buscar itens',
              style: TextStyle(
                color: _searchInk,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: _openFilters,
            style: TextButton.styleFrom(
              foregroundColor: _searchInk,
              backgroundColor: const Color(0xFFF2F5F9),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            child: const Text(
              'Filtros',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _query = value),
      onSubmitted: _submitSearch,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Buscar itens perdidos ou encontrados...',
        hintStyle: const TextStyle(color: _searchMuted, fontSize: 12),
        prefixIcon: const Icon(Icons.search, size: 19, color: _searchMuted),
        filled: true,
        fillColor: const Color(0xFFF5F7FA),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _searchBlue, width: 1),
        ),
      ),
    );
  }

  Widget _buildRecentSearches() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Buscas Recentes',
                style: TextStyle(
                  color: _searchInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: _clearRecentSearches,
              style: TextButton.styleFrom(
                foregroundColor: _searchBlue,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Limpar', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final query in _recentSearches)
          _RecentSearchRow(
            query: query,
            onTap: () => _selectRecentSearch(query),
          ),
      ],
    );
  }

  Widget _buildRecentItemsHeader(int count) {
    final itemCountLabel = count == 1
        ? '1 item próximo ao campus'
        : '$count itens próximos ao campus';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Itens recentes',
          style: TextStyle(
            color: _searchInk,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          itemCountLabel,
          style: const TextStyle(color: _searchMuted, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildItemsGrid(List<_SearchItem> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.79,
      ),
      itemBuilder: (context, index) => _RecentItemCard(item: items[index]),
    );
  }
}

class _RecentSearchRow extends StatelessWidget {
  final String query;
  final VoidCallback onTap;

  const _RecentSearchRow({required this.query, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF0F3F7))),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 13,
              backgroundColor: Color(0xFFF1F5F9),
              child: Icon(Icons.access_time, size: 14, color: _searchMuted),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                query,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _searchInk, fontSize: 11),
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFFB7C4D5), size: 19),
          ],
        ),
      ),
    );
  }
}

class _RecentItemCard extends StatelessWidget {
  final _SearchItem item;

  const _RecentItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final statusColor = item.isLost
        ? const Color(0xFFE34D59)
        : const Color(0xFF21875A);
    final statusBackground = item.isLost
        ? const Color(0xFFFFEEEE)
        : const Color(0xFFE8F7EF);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE9EEF5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C15233B),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _ItemIllustration(item: item)),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.isLost ? 'Perdido' : 'Encontrado',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _searchInk,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.timeAgo,
                  style: const TextStyle(color: _searchMuted, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemIllustration extends StatelessWidget {
  final _SearchItem item;

  const _ItemIllustration({required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.imageProtected) {
      return Container(
        color: const Color(0xFFEFF6FF),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: Colors.white,
                child: Text(
                  '?',
                  style: TextStyle(
                    color: _searchBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(height: 7),
              Text(
                'Imagem protegida',
                style: TextStyle(color: _searchMuted, fontSize: 9),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [item.imageColor, item.imageColor.withValues(alpha: 0.72)],
        ),
      ),
      child: Center(
        child: Icon(
          item.icon,
          color: item.isPhone ? const Color(0xFFE0E4E9) : Colors.white,
          size: item.isPhone ? 55 : 48,
        ),
      ),
    );
  }
}

class _EmptySearchResults extends StatelessWidget {
  const _EmptySearchResults();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 38, color: _searchMuted),
          SizedBox(height: 8),
          Text(
            'Nenhum item encontrado',
            style: TextStyle(color: _searchInk, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 4),
          Text(
            'Tente outra descrição ou ajuste os filtros.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _searchMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _SearchFilterSheet extends StatefulWidget {
  final _SearchFilter initialFilter;

  const _SearchFilterSheet({required this.initialFilter});

  @override
  State<_SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<_SearchFilterSheet> {
  late _SearchFilter _selectedFilter = widget.initialFilter;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Filtrar itens',
              style: TextStyle(
                color: _searchInk,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Tipo de publicação',
              style: TextStyle(color: _searchMuted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                _buildFilterChip('Todos', _SearchFilter.all),
                _buildFilterChip('Perdidos', _SearchFilter.lost),
                _buildFilterChip('Encontrados', _SearchFilter.found),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context, _selectedFilter),
              style: FilledButton.styleFrom(
                backgroundColor: _searchBlue,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, _SearchFilter filter) {
    final selected = _selectedFilter == filter;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedFilter = filter),
      selectedColor: const Color(0xFFE8F0FF),
      labelStyle: TextStyle(
        color: selected ? _searchBlue : _searchInk,
        fontSize: 12,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
      ),
      side: BorderSide(color: selected ? _searchBlue : const Color(0xFFE2E8F0)),
    );
  }
}

class _SearchItem {
  final String title;
  final String timeAgo;
  final String location;
  final bool isLost;
  final IconData icon;
  final Color imageColor;
  final bool imageProtected;
  final bool isPhone;

  const _SearchItem({
    required this.title,
    required this.timeAgo,
    required this.location,
    required this.isLost,
    required this.icon,
    required this.imageColor,
    this.imageProtected = false,
    this.isPhone = false,
  });
}

const List<_SearchItem> _searchItems = [
  _SearchItem(
    title: 'iPhone 14 Preto',
    timeAgo: '1h atrás',
    location: 'Biblioteca Central',
    isLost: true,
    icon: Icons.phone_iphone,
    imageColor: Color(0xFF262626),
    isPhone: true,
  ),
  _SearchItem(
    title: 'Carteira couro',
    timeAgo: '2h atrás',
    location: 'Bloco A',
    isLost: false,
    icon: Icons.wallet,
    imageColor: Color(0xFF7C654C),
    imageProtected: true,
  ),
  _SearchItem(
    title: 'Mochila preta',
    timeAgo: '3h atrás',
    location: 'Biblioteca Central',
    isLost: true,
    icon: Icons.backpack_outlined,
    imageColor: Color(0xFF34445B),
  ),
  _SearchItem(
    title: 'AirPods Pro',
    timeAgo: '4h atrás',
    location: 'Laboratório de informática',
    isLost: false,
    icon: Icons.headphones,
    imageColor: Color(0xFFB7D9F5),
    imageProtected: true,
  ),
  _SearchItem(
    title: 'Óculos de grau azul',
    timeAgo: '5h atrás',
    location: 'Bloco C',
    isLost: true,
    icon: Icons.visibility_outlined,
    imageColor: Color(0xFF537DA8),
  ),
  _SearchItem(
    title: 'Chaves com chaveiro urso',
    timeAgo: '6h atrás',
    location: 'Restaurante Universitário',
    isLost: false,
    icon: Icons.key,
    imageColor: Color(0xFFBEAA74),
    imageProtected: true,
  ),
];
