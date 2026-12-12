import 'package:flutter/material.dart';
import 'package:localsend_app/config/glass.dart';
import 'package:localsend_app/util/device_type_ext.dart';
import 'package:localsend_app/widget/glass/glass_surface.dart';
import 'package:localsend_isolates/model/device.dart';

/// One nearby device, rendered as a glass pane.
///
/// The old tile stacked a 46 px icon, a 20 px name and two filled badges on one
/// line; here the name gets the whole width, the icon shrinks into a small plate,
/// and the protocol/model become hairline chips. Same information, less ink.
class DeviceListTile extends StatelessWidget {
  final Device device;
  final bool isFavorite;

  /// If not null, this name is used instead of [Device.alias].
  /// This is the case when the device is marked as favorite.
  final String? nameOverride;

  final String? info;
  final double? progress;
  final VoidCallback? onTap;
  final VoidCallback? onDetailsTap;

  const DeviceListTile({
    required this.device,
    this.isFavorite = false,
    this.nameOverride,
    this.info,
    this.progress,
    this.onTap,
    this.onDetailsTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = progress != null;
    return GlassSurface(
      radius: Glass.rCard,
      active: active,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          _IconPlate(icon: device.deviceType.icon, highlight: isFavorite),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        nameOverride ?? device.alias,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: Glass.ink, height: 1.15),
                      ),
                    ),
                    if (isFavorite) ...[
                      const SizedBox(width: 7),
                      const _LiveDot(),
                    ],
                  ],
                ),
                const SizedBox(height: 7),
                if (info != null)
                  Text(info!, style: const TextStyle(fontSize: 12, color: Glass.inkMuted))
                else if (progress != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: const Color(0x1AFFFFFF),
                        color: Glass.live,
                      ),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Chip(label: device.https ? 'HTTPS' : 'HTTP'),
                      if (device.ip == null) const _Chip(label: 'WebRTC'),
                      if (device.deviceModel != null) _Chip(label: device.deviceModel!),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (onDetailsTap != null)
            IconButton(
              icon: const Icon(Icons.info_outline, size: 20),
              color: Glass.inkMuted,
              onPressed: onDetailsTap,
            )
          else
            const Icon(Icons.chevron_right, size: 20, color: Glass.inkFaint),
        ],
      ),
    );
  }
}

class _IconPlate extends StatelessWidget {
  const _IconPlate({required this.icon, required this.highlight});

  final IconData icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0x12FFFFFF),
        border: Border.all(color: highlight ? Glass.aurora.withValues(alpha: 0.55) : Glass.edgeSide, width: 1),
      ),
      child: Icon(icon, size: 22, color: highlight ? Glass.aurora : Glass.inkMuted),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0x1FFFFFFF), width: 1),
      ),
      child: Text(label, style: const TextStyle(fontSize: 10.5, color: Glass.inkMuted, height: 1.25)),
    );
  }
}

/// Small cyan dot: "this one is a favourite" without adding a badge row.
class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Glass.auroraAlt,
        boxShadow: [BoxShadow(color: Color(0x8022D3EE), blurRadius: 6)],
      ),
    );
  }
}
