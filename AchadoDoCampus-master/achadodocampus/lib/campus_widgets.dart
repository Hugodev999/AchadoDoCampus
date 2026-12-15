import 'package:flutter/material.dart';

const campusBlue = Color(0xFF155DFC);
const campusInk = Color(0xFF111C32);
const campusMuted = Color(0xFF526681);
const campusSubtle = Color(0xFFF5F7F9);
const campusInfo = Color(0xFFEDF5FF);

AppBar campusHeader(BuildContext context, String title, {String? subtitle}) =>
    AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      toolbarHeight: 64,
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        style: IconButton.styleFrom(backgroundColor: campusSubtle),
        onPressed: () => Navigator.maybePop(context),
        icon: const Icon(Icons.chevron_left, color: campusInk),
      ),
      titleSpacing: 8,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: campusInk,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle,
              style: const TextStyle(color: campusMuted, fontSize: 12),
            ),
        ],
      ),
    );

ButtonStyle campusPrimaryStyle() => FilledButton.styleFrom(
  backgroundColor: campusBlue,
  minimumSize: const Size(0, 48),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

Widget campusFooter(Widget child) => DecoratedBox(
  decoration: const BoxDecoration(
    color: Colors.white,
    border: Border(top: BorderSide(color: campusSubtle)),
  ),
  child: SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
    child: child,
  ),
);

class CampusBadge extends StatelessWidget {
  final String label;
  final Color foreground;
  final Color background;

  const CampusBadge(
    this.label, {
    super.key,
    this.foreground = const Color(0xFF08753B),
    this.background = const Color(0xFFEBFAF0),
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class FoundImageNotice extends StatelessWidget {
  final bool compact;

  const FoundImageNotice({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    const mark = CircleAvatar(
      backgroundColor: Colors.white,
      foregroundColor: campusBlue,
      child: Text(
        '?',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
    );
    final message = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        const Text(
          'Imagem não divulgada',
          style: TextStyle(color: campusInk, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(
          'A universidade mantém fotos e características específicas em sigilo para confirmar a identidade do proprietário.',
          textAlign: compact ? TextAlign.start : TextAlign.center,
          style: const TextStyle(color: campusMuted, height: 1.5, fontSize: 13),
        ),
      ],
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 13 : 26),
      decoration: BoxDecoration(
        color: campusInfo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3EEFF)),
      ),
      child: compact
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: 30, child: mark),
                const SizedBox(width: 10),
                Expanded(child: message),
              ],
            )
          : Column(children: [mark, const SizedBox(height: 14), message]),
    );
  }
}

String campusInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  if (parts.isEmpty) return 'U';
  final first = parts.first.characters.first;
  final last = parts.length > 1 ? parts.last.characters.first : '';
  return '$first$last'.toUpperCase();
}
