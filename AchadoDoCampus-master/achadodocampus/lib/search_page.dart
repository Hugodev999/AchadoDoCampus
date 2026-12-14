import 'dart:async';

import 'package:flutter/material.dart';

import 'api_service.dart';
import 'estruturas/pilha_buscas.dart';
import 'found_item_page.dart';
import 'lost_item_page.dart';

const Color _searchBlue = Color(0xFF2563EB);
const Color _searchInk = Color(0xFF15233B);
const Color _searchMuted = Color(0xFF8192AE);

enum _SearchFilter { all, lost, found }

class SearchPage extends StatefulWidget {
  final PilhaBuscas? historico;

  const SearchPage({super.key, this.historico});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final ApiService _api = ApiService();
  final TextEditingController _searchController = TextEditingController();
  late final PilhaBuscas _recentSearches = widget.historico ?? PilhaBuscas();
  Timer? _debounce;
  int _requestId = 0;
  List<_SearchItem> _items = [];
  bool _loading = true;
  String? _error;
  String _query = '';
  _SearchFilter _filter = _SearchFilter.all;

  @override
  void initState() {
    super.initState();
    _load(showSpinner: false);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final items = await _api.fetchItems(
        tipo: switch (_filter) {
          _SearchFilter.lost => 'PERDIDO',
          _SearchFilter.found => 'ENCONTRADO',
          _SearchFilter.all => null,
        },
        busca: _query,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _items = items.map(_SearchItem.fromApi).toList();
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _onQueryChanged(String value) {
    _query = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  void _selectRecentSearch(String query) {
    _debounce?.cancel();
    _searchController.text = query;
    setState(() {
      _query = query;
      _recentSearches.empilhar(query);
    });
    _load();
  }

  void _submitSearch(String query) {
    final value = query.trim();
    if (value.isEmpty) return;

    _debounce?.cancel();
    setState(() {
      _query = value;
      _recentSearches.empilhar(value);
    });
    _load();
  }

  void _clearRecentSearches() {
    _debounce?.cancel();
    _searchController.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _recentSearches.limpar();
      _query = '';
      _filter = _SearchFilter.all;
    });
    _load();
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
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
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
              _buildRecentItemsHeader(
                _loading || _error != null ? null : items.length,
              ),
              const SizedBox(height: 10),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                _SearchError(message: _error!, onRetry: _load)
              else if (items.isEmpty)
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
      onChanged: _onQueryChanged,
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
        for (final query in _recentSearches.doTopo)
          _RecentSearchRow(
            query: query,
            onTap: () => _selectRecentSearch(query),
          ),
      ],
    );
  }

  Widget _buildRecentItemsHeader(int? count) {
    final itemCountLabel = count == null
        ? ''
        : count == 1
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
      itemBuilder: (context, index) {
        final item = items[index];
        return InkWell(
          onTap: () => item.isLost
              ? LostItemPage.open(context, item.id)
              : FoundItemPage.open(context, item.id),
          child: _RecentItemCard(item: item),
        );
      },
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

    if (item.images.isNotEmpty) {
      final api = ApiService();
      return Image.network(
        api.imageUrl(item.images.first),
        headers: api.imageHeaders,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          color: const Color(0xFFEFF6FF),
          child: const Center(
            child: Icon(Icons.broken_image_outlined, color: _searchMuted, size: 34),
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
  final String id;
  final String title;
  final String timeAgo;
  final String location;
  final bool isLost;
  final IconData icon;
  final Color imageColor;
  final List<String> images;
  final bool imageProtected;
  final bool isPhone;

  const _SearchItem({
    required this.id,
    required this.title,
    required this.timeAgo,
    required this.location,
    required this.isLost,
    required this.icon,
    required this.imageColor,
    required this.images,
    this.imageProtected = false,
    this.isPhone = false,
  });

  /// Itens encontrados não mostram foto, para que só o dono consiga
  /// descrevê-los com precisão. O ícone vem do título e da categoria.
  factory _SearchItem.fromApi(ApiItem item) {
    final text = '${item.titulo} ${item.categoria}'.toLowerCase();
    bool has(List<String> words) => words.any(text.contains);

    final isPhone = has(['iphone', 'celular', 'smartphone']);
    final IconData icon;
    if (isPhone) {
      icon = Icons.phone_iphone;
    } else if (has(['airpod', 'fone', 'headphone'])) {
      icon = Icons.headphones;
    } else if (has(['mochila', 'bolsa'])) {
      icon = Icons.backpack_outlined;
    } else if (has(['chave'])) {
      icon = Icons.key;
    } else if (has(['óculos', 'oculos'])) {
      icon = Icons.visibility_outlined;
    } else if (has(['carteira'])) {
      icon = Icons.wallet;
    } else if (has(['eletrônicos', 'eletronicos'])) {
      icon = Icons.devices;
    } else if (has(['documento'])) {
      icon = Icons.description_outlined;
    } else if (has(['vestuário', 'vestuario'])) {
      icon = Icons.checkroom;
    } else {
      icon = Icons.inventory_2_outlined;
    }

    final Color color;
    if (has(['eletrônicos', 'eletronicos'])) {
      color = const Color(0xFF34445B);
    } else if (has(['documento'])) {
      color = const Color(0xFF7C654C);
    } else if (has(['vestuário', 'vestuario'])) {
      color = const Color(0xFF537DA8);
    } else {
      color = const Color(0xFFBEAA74);
    }

    return _SearchItem(
      id: item.id,
      title: item.titulo,
      timeAgo: item.timeAgo,
      location: item.local,
      isLost: item.isLost,
      icon: icon,
      imageColor: color,
      images: item.isLost ? item.imagens : const [],
      imageProtected: !item.isLost,
      isPhone: isPhone,
    );
  }
}

class _SearchError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _SearchError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 38, color: _searchMuted),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _searchInk, fontSize: 12),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }
}
