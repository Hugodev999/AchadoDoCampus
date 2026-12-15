import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_service.dart';
import 'campus_widgets.dart';
import 'estruturas/lista_feed.dart';
import 'found_item_page.dart';
import 'itens_perfil_repository.dart';
import 'lost_item_page.dart';

const Color _feedBlue = Color(0xFF2563EB);
const Color _feedInk = Color(0xFF15233B);
const Color _feedMuted = Color(0xFF8192AE);

class HomeFeedPage extends StatefulWidget {
  final ItensPerfilViewModel itens;
  final VoidCallback onProfile;

  const HomeFeedPage({super.key, required this.itens, required this.onProfile});

  @override
  State<HomeFeedPage> createState() => _HomeFeedPageState();
}

class _HomeFeedPageState extends State<HomeFeedPage> {
  final ApiService _api = ApiService();
  bool _showFoundItems = false;
  bool _loading = true;
  String? _error;
  int _requestId = 0;
  ListaFeed<_FeedPost> _posts = ListaFeed();

  @override
  void initState() {
    super.initState();
    _load(showSpinner: false);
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
        tipo: _showFoundItems ? 'ENCONTRADO' : 'PERDIDO',
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _posts = ListaFeed(items.map(_FeedPost.fromItem));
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

  void _selectTab(bool showFound) {
    if (_showFoundItems == showFound) {
      _load();
      return;
    }
    setState(() => _showFoundItems = showFound);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        _buildCategoryTabs(),
        Expanded(
          child: ListenableBuilder(
            listenable: widget.itens,
            builder: (_, _) => _buildBody(),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _feedMuted),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _load,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          _load(showSpinner: false),
          widget.itens.carregarSalvos(),
        ]);
      },
      child: _posts.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                Center(
                  child: Text(
                    'Nenhum item publicado ainda.',
                    style: TextStyle(color: _feedMuted),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: _posts.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final post = _posts[index];
                return _FeedPostCard(
                  post: post,
                  isSaved: widget.itens.estaSalvo(post.id),
                  onDetails: () => post.isLost
                      ? LostItemPage.open(context, post.id)
                      : FoundItemPage.open(context, post.id),
                  onSave:
                      widget.itens.carregandoSalvos ||
                          widget.itens.alterandoSalvos.contains(post.id)
                      ? null
                      : () => _alternarSalvo(post.item),
                );
              },
            ),
    );
  }

  Future<void> _alternarSalvo(ApiItem item) async {
    try {
      await widget.itens.alternarSalvo(item);
    } on ApiException catch (erro) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(erro.message)));
      }
    }
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          InkWell(
            onTap: widget.onProfile,
            borderRadius: BorderRadius.circular(30),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFE8F0FF),
              backgroundImage: _api.profilePhotoPath == null
                  ? null
                  : NetworkImage(
                      _api.imageUrl(_api.profilePhotoPath!),
                      headers: _api.imageHeaders,
                    ),
              child: _api.profilePhotoPath == null
                  ? Text(
                      _initials(_api.userName),
                      style: const TextStyle(
                        color: _feedBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.school_outlined, color: _feedBlue, size: 23),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Achados do Campus',
                    style: TextStyle(
                      color: _feedInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 36),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      height: 46,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE9EEF5))),
      ),
      child: Row(
        children: [
          _FeedTab(
            label: 'Itens perdidos',
            selected: !_showFoundItems,
            onTap: () => _selectTab(false),
          ),
          _FeedTab(
            label: 'Itens encontrados',
            selected: _showFoundItems,
            onTap: () => _selectTab(true),
          ),
        ],
      ),
    );
  }
}

class _FeedTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FeedTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Expanded(
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? _feedBlue : _feedMuted,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
            Container(
              height: 2,
              width: 92,
              color: selected ? _feedBlue : Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedPostCard extends StatelessWidget {
  final _FeedPost post;
  final bool isSaved;
  final VoidCallback onDetails;
  final VoidCallback? onSave;

  const _FeedPostCard({
    required this.post,
    required this.isSaved,
    required this.onDetails,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final resolvido = post.item.status == 'RESOLVIDO';
    final reivindicavel =
        !post.isLost &&
        !ApiService().isEquipe &&
        (post.item.status == 'DISPONIVEL' || post.item.status == 'ABERTO');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: post.avatarColor,
              child: Text(
                post.initials,
                style: const TextStyle(
                  color: _feedBlue,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(fontSize: 12),
                  children: [
                    TextSpan(
                      text: post.author,
                      style: const TextStyle(
                        color: _feedInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: '  · ${post.timeAgo}',
                      style: const TextStyle(color: _feedMuted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.only(left: post.isLost ? 0 : 43),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 9),
              Row(
                children: [
                  if (resolvido)
                    const CampusBadge('Resolvido')
                  else if (post.isLost)
                    const CampusBadge(
                      'Perdido',
                      foreground: Color(0xFFB91C1C),
                      background: Color(0xFFFFEEEE),
                    )
                  else
                    CampusBadge(
                      post.item.status == 'RESERVADO'
                          ? 'Reservado'
                          : 'Encontrado',
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      post.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _feedInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              if (!post.isLost)
                const FoundImageNotice(compact: true)
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: SizedBox(
                    height: 148,
                    child: post.images.isNotEmpty
                        ? _PostImagesGallery(images: post.images)
                        : post.showBackpack
                        ? const CustomPaint(painter: _BackpackPainter())
                        : _FoundItemIllustration(color: post.illustrationColor),
                  ),
                ),
              const SizedBox(height: 9),
              Row(
                children: [
                  const Icon(Icons.place, size: 14, color: _feedMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      post.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _feedMuted, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                post.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF536681),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                height: 42,
                child: ElevatedButton(
                  onPressed: onDetails,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _feedBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: Text(
                    reivindicavel ? 'Reivindicar' : 'Ver detalhes',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _FeedAction(
                    icon: Icons.ios_share_outlined,
                    label: 'Compartilhar',
                    onTap: () async {
                      final resumo = [
                        post.title,
                        if (post.location.isNotEmpty) post.location,
                        if (post.item.protocolo case final protocolo?)
                          'Protocolo #$protocolo',
                        'Achados do Campus · UnDF',
                      ].join('\n');
                      await Clipboard.setData(ClipboardData(text: resumo));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Resumo copiado para compartilhar.'),
                          ),
                        );
                      }
                    },
                  ),
                  _FeedAction(
                    icon: isSaved ? Icons.bookmark : Icons.bookmark_border,
                    label: isSaved ? 'Salvo' : 'Salvar',
                    onTap: onSave,
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFF0F3F8)),
      ],
    );
  }
}

class _FeedAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _FeedAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: _feedMuted),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _feedMuted, fontSize: 10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoundItemIllustration extends StatelessWidget {
  final Color color;

  const _FoundItemIllustration({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF0F5FC),
      child: Center(
        child: Icon(Icons.menu_book_rounded, size: 76, color: color),
      ),
    );
  }
}

class _BackpackPainter extends CustomPainter {
  const _BackpackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = const Color(0xFFDCE4EB);
    canvas.drawRect(Offset.zero & size, background);
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.56, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width * 0.28, size.height),
      Paint()..color = const Color(0xFFE9EEF2),
    );

    final left = size.width * 0.31;
    final top = size.height * 0.1;
    final width = size.width * 0.4;
    final height = size.height * 0.82;
    final strapPaint = Paint()
      ..color = const Color(0xFF182333)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(left + width * 0.15, top + height * 0.16),
      Offset(left - width * 0.04, top + height * 0.76),
      strapPaint,
    );
    canvas.drawLine(
      Offset(left + width * 0.82, top + height * 0.16),
      Offset(left + width * 1.03, top + height * 0.76),
      strapPaint,
    );

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, width, height),
      const Radius.circular(20),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF28374B));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          left + width * 0.1,
          top + height * 0.56,
          width * 0.8,
          height * 0.27,
        ),
        const Radius.circular(11),
      ),
      Paint()..color = const Color(0xFF35465D),
    );
    canvas.drawLine(
      Offset(left + width * 0.12, top + height * 0.56),
      Offset(left + width * 0.88, top + height * 0.56),
      Paint()
        ..color = const Color(0xFF111B29)
        ..strokeWidth = 2,
    );
    final handle = Path()
      ..moveTo(left + width * 0.38, top + height * 0.04)
      ..quadraticBezierTo(
        left + width * 0.5,
        top - height * 0.09,
        left + width * 0.62,
        top + height * 0.04,
      );
    canvas.drawPath(
      handle,
      Paint()
        ..color = const Color(0xFF192536)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + width * 0.48, top + height * 0.72, 8, 12),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFF1C84B),
    );
  }

  @override
  bool shouldRepaint(covariant _BackpackPainter oldDelegate) => false;
}

class _PostImagesGallery extends StatefulWidget {
  final List<String> images;

  const _PostImagesGallery({required this.images});

  @override
  State<_PostImagesGallery> createState() => _PostImagesGalleryState();
}

class _PostImagesGalleryState extends State<_PostImagesGallery> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final api = ApiService();
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: widget.images.length,
          onPageChanged: (index) => setState(() => _currentIndex = index),
          itemBuilder: (context, index) => Image.network(
            api.imageUrl(widget.images[index]),
            headers: api.imageHeaders,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: const Color(0xFFEAF0F8),
              alignment: Alignment.center,
              child: const Icon(
                Icons.broken_image_outlined,
                color: _feedMuted,
                size: 32,
              ),
            ),
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                color: const Color(0xFFEAF0F8),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            },
          ),
        ),
        if (widget.images.length > 1)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_currentIndex + 1}/${widget.images.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FeedPost {
  final ApiItem item;
  final String id;
  final String author;
  final String initials;
  final String timeAgo;
  final String title;
  final String location;
  final String description;
  final List<String> images;
  final Color avatarColor;
  final bool isLost;
  final bool showBackpack;
  final Color illustrationColor;

  const _FeedPost({
    required this.item,
    required this.id,
    required this.author,
    required this.initials,
    required this.timeAgo,
    required this.title,
    required this.location,
    required this.description,
    required this.images,
    required this.avatarColor,
    required this.isLost,
    this.showBackpack = false,
    this.illustrationColor = _feedBlue,
  });

  factory _FeedPost.fromItem(ApiItem item) {
    return _FeedPost(
      item: item,
      id: item.id,
      author: item.autorNome,
      initials: _initialsOf(item.autorNome),
      timeAgo: item.timeAgo,
      title: item.titulo,
      location: item.local,
      description: item.descricao,
      images: item.isLost ? item.imagens : const [],
      avatarColor: const Color(0xFFDCEAFF),
      isLost: item.isLost,
      showBackpack: item.titulo.toLowerCase().contains('mochila'),
      illustrationColor: item.isLost ? _feedBlue : const Color(0xFF7187A8),
    );
  }
}

String _initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}
