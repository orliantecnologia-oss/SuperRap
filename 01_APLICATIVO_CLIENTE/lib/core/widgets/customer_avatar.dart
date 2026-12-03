import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/auth/presentation/controllers/app_state_controller.dart';
import '../theme/app_tokens.dart';
import 'app_asset_image.dart';
import 'app_pressable.dart';

final Map<int, Uint8List> _avatarByteCache = <int, Uint8List>{};

Uint8List? _decodeAvatarBytes(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final key = raw.hashCode;
  final cached = _avatarByteCache[key];
  if (cached != null) return cached;
  try {
    final normalized = raw.startsWith('data:image') && raw.contains(',')
        ? raw.substring(raw.indexOf(',') + 1)
        : raw;
    final bytes = base64Decode(normalized);
    if (bytes.isEmpty) return null;
    if (_avatarByteCache.length > 8) {
      _avatarByteCache.clear();
    }
    _avatarByteCache[key] = bytes;
    return bytes;
  } catch (_) {
    return null;
  }
}

/// Reusable circular customer avatar that shows a memory-cached profile photo
/// (captured from camera or loaded from device) or crisp initials fallback.
class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar({
    super.key,
    required this.customerName,
    this.photoBase64,
    this.radius = 22,
    this.showEditBadge = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String customerName;
  final String? photoBase64;
  final double radius;
  final bool showEditBadge;
  final Color? backgroundColor;
  final Color? foregroundColor;

  static String initialsFor(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'SR';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bg = backgroundColor ?? tokens.brandSolid;
    final fg = foregroundColor ?? Colors.white;
    final bytes = _decodeAvatarBytes(photoBase64);
    final size = radius * 2;
    final fontSize = (radius * 0.62).clamp(11.0, 22.0);

    final Widget coreCircle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(
          color: bytes != null
              ? tokens.brandPrimary.withValues(alpha: 0.45)
              : Colors.transparent,
          width: bytes != null ? 1.5 : 0.0,
        ),
        boxShadow: tokens.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: bytes != null
          ? Image.memory(
              bytes,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => Center(
                child: Text(
                  initialsFor(customerName),
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    fontSize: fontSize,
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                initialsFor(customerName),
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontSize: fontSize,
                ),
              ),
            ),
    );

    if (!showEditBadge) return coreCircle;

    final badgeSize = (radius * 0.72).clamp(20.0, 26.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        coreCircle,
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: tokens.brandPrimary,
              shape: BoxShape.circle,
              border: Border.all(color: tokens.surface, width: 2),
            ),
            child: const Icon(
              LucideIcons.camera,
              size: 13,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

/// Opens a modern modal bottom sheet allowing the user to capture a profile
/// photo right away via Camera or choose one from the device gallery/files.
Future<void> showProfilePhotoPickerSheet({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  HapticFeedback.lightImpact();

  final picker = ImagePicker();

  Future<void> pickFrom(BuildContext sheetCtx, ImageSource source) async {
    HapticFeedback.selectionClick();
    try {
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 82,
        preferredCameraDevice: CameraDevice.front,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return;

      if (bytes.length > 3 * 1024 * 1024) {
        if (sheetCtx.mounted) {
          Navigator.of(sheetCtx).pop();
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'A imagem selecionada excede 3 MB. Escolha uma foto menor.',
              ),
            ),
          );
        }
        return;
      }

      await ref
          .read(appStateProvider.notifier)
          .updateCustomerPhotoBase64(base64Encode(bytes));
      if (sheetCtx.mounted) {
        Navigator.of(sheetCtx).pop();
      }
      if (context.mounted) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto de perfil atualizada com sucesso.'),
          ),
        );
      }
    } catch (_) {
      if (sheetCtx.mounted) {
        Navigator.of(sheetCtx).pop();
      }
      if (context.mounted) {
        final msg = source == ImageSource.camera
            ? 'Câmera indisponível neste aparelho ou navegador. Tente carregar uma foto da galeria.'
            : 'Não foi possível acessar as fotos do aparelho.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    }
  }

  await showCraftBottomSheet<void>(
    context: context,
    builder: (sheetCtx) {
      final state = ref.watch(appStateProvider);
      final notifier = ref.read(appStateProvider.notifier);
      final tokens = sheetCtx.tokens;
      final theme = Theme.of(sheetCtx);
      final hasPhoto =
          state.customerPhotoBase64 != null &&
          state.customerPhotoBase64!.isNotEmpty;

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CustomerAvatar(
                  customerName: state.customerName,
                  photoBase64: state.customerPhotoBase64,
                  radius: 28,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Foto do perfil',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tire uma foto na hora ou selecione da galeria do aparelho.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _PhotoSourceTile(
              icon: LucideIcons.camera,
              title: 'Tirar foto agora',
              subtitle: 'Usar a câmera para capturar sua foto na hora',
              accent: tokens.brandPrimary,
              onTap: () => pickFrom(sheetCtx, ImageSource.camera),
            ),
            const SizedBox(height: 10),
            _PhotoSourceTile(
              icon: LucideIcons.imagePlus,
              title: 'Carregar do aparelho',
              subtitle: 'Escolher imagem da galeria ou arquivos',
              accent: tokens.brandSolid,
              onTap: () => pickFrom(sheetCtx, ImageSource.gallery),
            ),
            if (hasPhoto) ...[
              const SizedBox(height: 10),
              _PhotoSourceTile(
                icon: LucideIcons.trash2,
                title: 'Remover foto atual',
                subtitle: 'Voltar para iniciais do seu nome',
                accent: tokens.danger,
                onTap: () async {
                  HapticFeedback.selectionClick();
                  await notifier.updateCustomerPhotoBase64(null);
                  if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                },
              ),
            ],
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(sheetCtx).pop(),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      );
    },
  );
}

class _PhotoSourceTile extends StatelessWidget {
  const _PhotoSourceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return AppPressable(
      semanticLabel: '$title. $subtitle',
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: tokens.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
