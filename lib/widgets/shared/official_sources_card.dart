import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../utils/map_launcher.dart';

/// Shared non-government disclaimer + clickable official transit source links card.
class OfficialSourcesCard extends StatelessWidget {
  final bool isGujarati;
  final List<TransitSourceInfo> sources;
  final bool showDisclaimer;
  final bool compact;
  final Widget? footerAction;

  const OfficialSourcesCard({
    super.key,
    required this.isGujarati,
    this.sources = AppTransitSources.all,
    this.showDisclaimer = true,
    this.compact = false,
    this.footerAction,
  });

  @override
  Widget build(BuildContext context) {
    final padding = compact ? const EdgeInsets.all(11) : const EdgeInsets.all(14);
    final heading = isGujarati
        ? 'માહિતીના મૂળ પરિવહન સ્ત્રોત (Official Sources)'
        : 'Official Sources of Information';

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: compact ? const Color(0xFFF8FAFC) : AppTheme.cardSurface,
        borderRadius: BorderRadius.circular(compact ? 12 : 14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showDisclaimer) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.description_outlined,
                  size: compact ? 14 : 16,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    AppTransitSources.disclaimerText(gujarati: isGujarati),
                    style: TextStyle(
                      fontSize: compact ? 11 : 11.5,
                      height: 1.4,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 8 : 10),
          ],
          Text(
            heading,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w800,
              color: AppTheme.obsidian,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: sources.map((source) {
              return _SourceLinkChip(
                label: source.label(gujarati: isGujarati),
                onTap: () => MapLauncher.openExternalUrl(context, source.url),
              );
            }).toList(),
          ),
          if (footerAction != null) ...[
            const SizedBox(height: 8),
            footerAction!,
          ],
        ],
      ),
    );
  }
}

/// Ultra-compact inline source link strip for timetable, metro, and trip detail views.
class OfficialSourceLinksRow extends StatelessWidget {
  final bool isGujarati;
  final List<TransitSourceInfo> sources;
  final String? prefixText;

  const OfficialSourceLinksRow({
    super.key,
    required this.isGujarati,
    required this.sources,
    this.prefixText,
  });

  @override
  Widget build(BuildContext context) {
    final prefix = prefixText ??
        (isGujarati ? 'સત્તાવાર સ્ત્રોત:' : 'Official source:');

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        Text(
          prefix,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
        ...sources.map((source) {
          return InkWell(
            onTap: () => MapLauncher.openExternalUrl(context, source.url),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    source.label(gujarati: isGujarati),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.cobalt,
                      decoration: TextDecoration.underline,
                      decorationColor: AppTheme.cobalt,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.open_in_new_rounded,
                    size: 11,
                    color: AppTheme.cobalt,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _SourceLinkChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SourceLinkChip({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cobaltSoft,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.cobaltBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onCobaltSoft,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.open_in_new_rounded,
                size: 11.5,
                color: AppTheme.onCobaltSoft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
