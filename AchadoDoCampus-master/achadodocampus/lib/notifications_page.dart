import 'package:flutter/material.dart';

import 'api_service.dart';

const Color _notificationBlue = Color(0xFF2563EB);
const Color _notificationInk = Color(0xFF15233B);
const Color _notificationMuted = Color(0xFF8192AE);
const Color _notificationBackground = Color(0xFFF5F8FC);

class NotificationsPage extends StatefulWidget {
  final ValueChanged<int>? onUnreadCountChanged;
  final Future<void> Function()? onOpenClaims;

  const NotificationsPage({
    super.key,
    this.onUnreadCountChanged,
    this.onOpenClaims,
  });

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final ApiService _api = ApiService();
  List<ApiNotification> _notifications = [];
  int _unreadCount = 0;
  bool _loading = true;
  bool _markingAll = false;
  bool _showOnlyUnread = false;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load(showSpinner: false);
  }

  Future<void> _load({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final notificationsFuture = _api.fetchNotifications();
      final countFuture = _api.fetchUnreadNotificationCount();
      final notifications = await notificationsFuture;
      final unreadCount = await countFuture;
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _notifications = notifications;
        _unreadCount = unreadCount;
        _loading = false;
        _error = null;
      });
      widget.onUnreadCountChanged?.call(unreadCount);
    } on ApiException catch (e) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _markAsRead(ApiNotification notification) async {
    if (notification.lida) return;
    try {
      await _api.markNotificationAsRead(notification.id);
      await _load(showSpinner: false);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    if (_unreadCount == 0 || _markingAll) return;
    setState(() => _markingAll = true);
    try {
      await _api.markAllNotificationsAsRead();
      await _load(showSpinner: false);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _openNotification(ApiNotification notification) async {
    final abrirPerfil = widget.onOpenClaims;
    final isClaim = notification.tipo == 'REIVINDICACAO_APROVADA' ||
        notification.tipo == 'REIVINDICACAO_RECUSADA';
    await Future.wait([
      _markAsRead(notification),
      if (isClaim && abrirPerfil != null) abrirPerfil(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final visibleNotifications = _showOnlyUnread
        ? _notifications.where((notification) => !notification.lida).toList()
        : _notifications;

    return Column(
      children: [
        _buildHeader(),
        _buildFilters(),
        Expanded(
          child: _buildBody(visibleNotifications),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notificações',
                  style: TextStyle(
                    color: _notificationInk,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Fique por dentro das novidades do campus.',
                  style: TextStyle(
                    color: _notificationMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markingAll ? null : _markAllAsRead,
              style: TextButton.styleFrom(
                foregroundColor: _notificationBlue,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
              child: _markingAll
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Marcar todas\ncomo lidas',
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 13),
      child: Row(
        children: [
          _FilterChip(
            label: 'Todas',
            selected: !_showOnlyUnread,
            onTap: () => setState(() => _showOnlyUnread = false),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: _unreadCount > 0 ? 'Não lidas ($_unreadCount)' : 'Não lidas',
            selected: _showOnlyUnread,
            onTap: () => setState(() => _showOnlyUnread = true),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<ApiNotification> notifications) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.notifications_off_outlined,
                  color: _notificationMuted, size: 38),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _notificationMuted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => _load(), child: const Text('Tentar novamente')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(showSpinner: false),
      child: notifications.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 92),
                Icon(
                  _showOnlyUnread
                      ? Icons.mark_email_read_outlined
                      : Icons.notifications_none_rounded,
                  color: const Color(0xFFB7C4D6),
                  size: 54,
                ),
                const SizedBox(height: 14),
                Text(
                  _showOnlyUnread
                      ? 'Tudo em dia por aqui!'
                      : 'Nenhuma notificação ainda',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _notificationInk,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _showOnlyUnread
                      ? 'Você já visualizou todas as novidades.'
                      : 'Quando houver novidades no campus, elas aparecerão aqui.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _notificationMuted, fontSize: 12),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              itemCount: notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return _NotificationTile(
                  notification: notification,
                  onTap: () => _openNotification(notification),
                );
              },
            ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEAF1FF) : _notificationBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(0xFFBBD0FF) : const Color(0xFFE9EEF5),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _notificationBlue : _notificationMuted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final ApiNotification notification;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });

  IconData get _icon {
    switch (notification.tipo) {
      case 'NOVO_ITEM':
        return Icons.inventory_2_outlined;
      case 'NOVO_COMENTARIO':
        return Icons.chat_bubble_outline_rounded;
      case 'ITEM_ATUALIZADO':
        return Icons.update_rounded;
      case 'REIVINDICACAO_APROVADA':
        return Icons.task_alt_rounded;
      case 'REIVINDICACAO_RECUSADA':
        return Icons.info_outline_rounded;
      default:
        return Icons.campaign_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = !notification.lida;
    return Material(
      color: unread ? const Color(0xFFF0F5FF) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: unread ? const Color(0xFFD8E5FF) : const Color(0xFFE9EEF5),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: unread ? const Color(0xFFDCE8FF) : const Color(0xFFF0F3F8),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _icon,
                  color: unread ? _notificationBlue : _notificationMuted,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.titulo,
                      style: const TextStyle(
                        color: _notificationInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.mensagem,
                      style: const TextStyle(
                        color: Color(0xFF667894),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    if (notification.itemTitulo != null &&
                        notification.itemTitulo!.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Text(
                        notification.itemTitulo!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _notificationBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      notification.timeAgo,
                      style: const TextStyle(
                        color: _notificationMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 5),
                  decoration: const BoxDecoration(
                    color: _notificationBlue,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
