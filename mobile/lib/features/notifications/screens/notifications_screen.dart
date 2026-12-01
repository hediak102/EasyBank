import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../account/screens/demande_status_screen.dart';
import '../data/notification_model.dart';
import '../data/notification_repository.dart';

class NotificationsScreen extends StatefulWidget {
  final String email;
  final String password;
  final NotificationRepository? repository;

  const NotificationsScreen({
    super.key,
    required this.email,
    required this.password,
    this.repository,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationRepository _repository =
      widget.repository ?? NotificationRepository();

  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  bool _isMarkingAll = false;
  int? _updatingId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadNotifications());
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final notifications = await _repository.getNotifications(
        email: widget.email,
        password: widget.password,
      );
      if (!mounted) return;
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } on NotificationRepositoryException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _markAllAsRead() async {
    setState(() => _isMarkingAll = true);
    try {
      await _repository.markAllAsRead(
        email: widget.email,
        password: widget.password,
      );
      if (!mounted) return;
      setState(() {
        _notifications = _notifications
            .map((notification) => notification.copyWith(lu: true))
            .toList();
        _isMarkingAll = false;
      });
    } on NotificationRepositoryException catch (error) {
      if (!mounted) return;
      setState(() => _isMarkingAll = false);
      _showError(error.message);
    }
  }

  Future<void> _openNotification(NotificationModel notification) async {
    if (!notification.lu) {
      setState(() => _updatingId = notification.id);
      try {
        await _repository.markAsRead(
          email: widget.email,
          password: widget.password,
          id: notification.id,
        );
        if (!mounted) return;
        setState(() {
          _notifications = _notifications
              .map(
                (item) =>
                    item.id == notification.id ? item.copyWith(lu: true) : item,
              )
              .toList();
          _updatingId = null;
        });
      } on NotificationRepositoryException catch (error) {
        if (!mounted) return;
        setState(() => _updatingId = null);
        _showError(error.message);
        return;
      }
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DemandeStatusScreen(email: widget.email, password: widget.password),
      ),
    );
    if (mounted) await _loadNotifications();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _notifications.any((notification) => !notification.lu);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Notifications',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: _isMarkingAll || _isLoading ? null : _markAllAsRead,
              child: _isMarkingAll
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Tout lire'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _isLoading && _notifications.isEmpty && _errorMessage == null
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.darkGreen,
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.darkGreen,
                    onRefresh: _loadNotifications,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (_errorMessage != null)
                          _ErrorState(
                            message: _errorMessage!,
                            onRetry: _loadNotifications,
                          )
                        else if (_notifications.isEmpty)
                          const _EmptyState()
                        else ...[
                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: LinearProgressIndicator(
                                color: AppColors.darkGreen,
                              ),
                            ),
                          for (final notification in _notifications) ...[
                            _NotificationCard(
                              notification: notification,
                              isUpdating: _updatingId == notification.id,
                              onTap: () => _openNotification(notification),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final bool isUpdating;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.isUpdating,
    required this.onTap,
  });

  bool get _isApproved => notification.type == 'DEMANDE_VALIDEE';
  bool get _isRefused => notification.type == 'DEMANDE_REFUSEE';

  Color get _iconColor {
    if (_isApproved) return AppColors.darkGreen;
    if (_isRefused) return AppColors.error;
    return AppColors.accentGreen;
  }

  Color get _iconBackground {
    if (_isApproved) return AppColors.lightGreen;
    if (_isRefused) return AppColors.error.withValues(alpha: 0.1);
    return AppColors.background;
  }

  IconData get _icon {
    if (_isApproved) return Icons.check_circle_outline;
    if (_isRefused) return Icons.cancel_outlined;
    return Icons.notifications_none;
  }

  String get _formattedDate {
    final date = notification.dateCreation.toLocal();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} à $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final unread = !notification.lu;
    return Card(
      key: ValueKey('notification-card-${notification.id}'),
      color: unread
          ? AppColors.lightGreen.withValues(alpha: 0.65)
          : Colors.white,
      elevation: unread ? 1 : 0,
      shadowColor: AppColors.cardShadow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: isUpdating ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon, color: _iconColor, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.titre,
                            style: TextStyle(
                              color: AppColors.text,
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (isUpdating)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else if (unread)
                          Container(
                            key: ValueKey(
                              'notification-unread-dot-${notification.id}',
                            ),
                            width: 9,
                            height: 9,
                            margin: const EdgeInsets.only(left: 8, top: 5),
                            decoration: const BoxDecoration(
                              color: AppColors.accentGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      notification.message,
                      style: const TextStyle(
                        color: AppColors.greyText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      _formattedDate,
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 12,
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
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.lightGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none,
              size: 34,
              color: AppColors.darkGreen,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Aucune notification pour le moment',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 20),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 44,
            color: AppColors.error,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.greyText),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}
