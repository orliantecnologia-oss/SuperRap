import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'banner_image_picker.dart';

/// Complete Admin Studio for managing up to 5 auto-sliding banners across
/// Onboarding (`800 x 640 px`), Home (`1200 x 540 px`), Offers (`1200 x 480 px`),
/// plus all 12 Supermarket Category showcase banners (`800 x 420 px`).
class BannerStudioPanel extends StatefulWidget {
  const BannerStudioPanel({
    super.key,
    required this.dio,
    required this.initialBanners,
    this.initialCategories = const [],
    required this.initialSpecs,
    required this.onPublished,
  });

  final Dio dio;
  final Map<String, dynamic> initialBanners;
  final List<dynamic> initialCategories;
  final Map<String, dynamic> initialSpecs;
  final Future<void> Function() onPublished;

  @override
  State<BannerStudioPanel> createState() => _BannerStudioPanelState();
}

class _BannerStudioPanelState extends State<BannerStudioPanel> {
  String _slot = 'home'; // 'onboarding' | 'home' | 'offers' | 'categories'
  int _selectedIdx = 0;
  bool _saving = false;
  String? _uploadFeedback;

  late Map<String, List<Map<String, dynamic>>> _slidesBySlot;
  late List<Map<String, dynamic>> _categories;

  final _badgeCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _subtitleCtrl = TextEditingController();
  final _ctaCtrl = TextEditingController();
  final _imageCtrl = TextEditingController();

  static const _presetAssets = {
    'onboarding_bag.jpg': 'assets/images/editorial/onboarding_bag.jpg',
    'home_banner_01.jpg': 'assets/images/editorial/home_banner_01.jpg',
    'home_banner_02.jpg': 'assets/images/editorial/home_banner_02.jpg',
    'home_banner_03.jpg': 'assets/images/editorial/home_banner_03.jpg',
    'home_banner_04.jpg': 'assets/images/editorial/home_banner_04.jpg',
    'home_banner_05.jpg': 'assets/images/editorial/home_banner_05.jpg',
    'offers_banner_01.jpg': 'assets/images/editorial/offers_banner_01.jpg',
    'offers_banner_02.jpg': 'assets/images/editorial/offers_banner_02.jpg',
    'offers_banner_03.jpg': 'assets/images/editorial/offers_banner_03.jpg',
    'cat_hortifruti.jpg': 'assets/images/categories/cat_hortifruti.jpg',
    'cat_acougue.jpg': 'assets/images/categories/cat_acougue.jpg',
    'cat_padaria.jpg': 'assets/images/categories/cat_padaria.jpg',
    'cat_mercearia.jpg': 'assets/images/categories/cat_mercearia.jpg',
    'cat_bebidas.jpg': 'assets/images/categories/cat_bebidas.jpg',
    'cat_laticinios.jpg': 'assets/images/categories/cat_laticinios.jpg',
  };

  static const _routeOptions = {
    '/home': 'Página Inicial (/home)',
    '/offers': 'Seção de Ofertas (/offers)',
    '/next-purchase': 'Sua Próxima Compra (/next-purchase)',
    '/smart-savings': 'Economia Inteligente (/smart-savings)',
    '/search?cat=hortifruti': 'Categoria Hortifruti',
    '/search?cat=acougue': 'Categoria Açougue',
    '/search?cat=padaria': 'Categoria Padaria',
    '/assistant': 'Assistente IA OpenRouter (/assistant)',
    '/lists': 'Minhas Listas (/lists)',
  };

  static const _transitionOptions = {
    'parallax_slide': 'Parallax 3D + Profundidade',
    'zoom_fade': 'Zoom Editorial + Crossfade',
    'soft_curtain': 'Revelação Suave em Cortina',
  };

  @override
  void initState() {
    super.initState();
    _syncFromProps();
  }

  @override
  void didUpdateWidget(covariant BannerStudioPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.initialBanners != widget.initialBanners ||
            oldWidget.initialCategories != widget.initialCategories) &&
        !_saving) {
      _syncFromProps();
    }
  }

  void _syncFromProps() {
    List<Map<String, dynamic>> parseSlot(
      String key,
      List<Map<String, dynamic>> fallback,
    ) {
      final raw = widget.initialBanners[key];
      if (raw is List && raw.isNotEmpty) {
        return raw
            .whereType<Map<Object?, Object?>>()
            .map((m) => Map<String, dynamic>.from(m))
            .take(5)
            .toList();
      }
      return fallback;
    }

    _slidesBySlot = {
      'onboarding': parseSlot('onboarding', _fallbackOnboarding),
      'home': parseSlot('home', _fallbackHome),
      'offers': parseSlot('offers', _fallbackOffers),
    };

    final rawCats = widget.initialCategories;
    if (rawCats.isNotEmpty) {
      _categories = rawCats
          .whereType<Map<Object?, Object?>>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } else {
      _categories = _fallbackCategories
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }

    _selectedIdx = 0;
    _loadCurrentIntoControllers();
  }

  bool get _isCategoriesMode => _slot == 'categories';

  List<Map<String, dynamic>> get _currentItems =>
      _isCategoriesMode ? _categories : (_slidesBySlot[_slot] ?? []);

  Map<String, dynamic> get _currentItem {
    final list = _currentItems;
    if (list.isEmpty) return {};
    return list[_selectedIdx.clamp(0, list.length - 1)];
  }

  Map<String, dynamic> get _spec {
    final raw = widget.initialSpecs[_slot];
    if (raw is Map<Object?, Object?>) return Map<String, dynamic>.from(raw);
    return switch (_slot) {
      'onboarding' => {
          'label': 'Banner Inicial (Boas-vindas / Primeiro Acesso)',
          'recommendedWidth': 800,
          'recommendedHeight': 640,
          'aspectRatio': '5:4 (1.25:1)',
          'formats': 'JPG, PNG ou WebP até 2 MB',
          'maxSlides': 5,
          'safeAreaHint':
              'Passa automaticamente a cada 5s ao abrir o app. Posicione o assunto à direita.',
        },
      'offers' => {
          'label': 'Banner Interno (Seção de Ofertas)',
          'recommendedWidth': 1200,
          'recommendedHeight': 480,
          'aspectRatio': '5:2 (2.50:1)',
          'formats': 'JPG, PNG ou WebP até 2 MB',
          'maxSlides': 5,
          'safeAreaHint':
              'Mantenha textos fora da arte; selo, título e botão CTA são aplicados automaticamente à esquerda.',
        },
      'categories' => {
          'label': 'Vitrine de Categorias / Corredores (Carrossel Auto 5s)',
          'recommendedWidth': 800,
          'recommendedHeight': 420,
          'aspectRatio': '~1.9:1',
          'formats': 'JPG, PNG ou WebP até 2 MB',
          'maxSlides': 12,
          'safeAreaHint':
              'Cada categoria desliza automaticamente a cada 5s na Home. Use fotos limpas sem texto embutido.',
        },
      _ => {
          'label': 'Banner Principal (Página Inicial)',
          'recommendedWidth': 1200,
          'recommendedHeight': 540,
          'aspectRatio': '20:9 (~2.22:1)',
          'formats': 'JPG, PNG ou WebP até 2 MB',
          'maxSlides': 5,
          'safeAreaHint':
              'Posicione o elemento principal à direita; os 48% esquerdos recebem gradiente de leitura.',
        },
    };
  }

  void _loadCurrentIntoControllers() {
    final s = _currentItem;
    if (_isCategoriesMode) {
      _titleCtrl.text = (s['name'] as String?) ?? '';
      _subtitleCtrl.text = (s['subtitle'] as String?) ?? '';
      _imageCtrl.text = (s['image'] as String?) ?? '';
      _badgeCtrl.clear();
      _ctaCtrl.clear();
    } else {
      _badgeCtrl.text = (s['badge'] as String?) ?? '';
      _titleCtrl.text = (s['title'] as String?) ?? '';
      _subtitleCtrl.text = (s['subtitle'] as String?) ?? '';
      _ctaCtrl.text = (s['ctaLabel'] as String?) ?? '';
      _imageCtrl.text = (s['imageUrl'] as String?) ?? '';
    }
    _uploadFeedback = null;
  }

  void _updateField(String key, dynamic val) {
    final list = _currentItems;
    if (list.isEmpty) return;
    final idx = _selectedIdx.clamp(0, list.length - 1);
    setState(() {
      list[idx] = {...list[idx], key: val};
    });
  }

  @override
  void dispose() {
    _badgeCtrl.dispose();
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _ctaCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }

  Future<void> _handlePickFile() async {
    final picked = await pickBannerImageFile();
    if (!mounted || picked == null) return;
    final recW = (_spec['recommendedWidth'] as num?)?.toInt() ?? 1200;
    final recH = (_spec['recommendedHeight'] as num?)?.toInt() ?? 540;
    final expectedRatio = recW / recH;
    final actualRatio = picked.height == 0 ? 0.0 : picked.width / picked.height;
    final ratioDiff = (actualRatio - expectedRatio).abs();
    final kb = (picked.bytesLength / 1024).round();
    final ratioOk = ratioDiff <= 0.45 && picked.width >= 600;

    setState(() {
      _imageCtrl.text = picked.dataUrl;
      _uploadFeedback = ratioOk
          ? 'OK: "${picked.fileName}" (${picked.width}×${picked.height} px · $kb KB) compatível com $recW×$recH px.'
          : 'Aviso: "${picked.fileName}" tem ${picked.width}×${picked.height} px ($kb KB). Recomendado $recW×$recH px (${_spec['aspectRatio']}) para evitar corte.';
    });
    _updateField(_isCategoriesMode ? 'image' : 'imageUrl', picked.dataUrl);
  }

  void _addSlide() {
    if (_isCategoriesMode) return;
    final list = _currentItems;
    if (list.length >= 5) return;
    final nextNum = list.length + 1;
    final defaultAsset = switch (_slot) {
      'onboarding' => 'assets/images/editorial/onboarding_bag.jpg',
      'offers' => 'assets/images/editorial/offers_banner_01.jpg',
      _ => 'assets/images/editorial/home_banner_01.jpg',
    };
    setState(() {
      list.add({
        'id': '${_slot}_slide_${DateTime.now().millisecondsSinceEpoch}',
        'slot': _slot,
        'badge': 'Campanha #$nextNum',
        'title': 'Novo destaque promocional #$nextNum',
        'subtitle': 'Oferta verificada com estoque ativo na unidade.',
        'ctaLabel': 'Conferir agora',
        'routeTarget': _slot == 'onboarding' ? '/home' : '/offers',
        'imageUrl': defaultAsset,
        'transitionEffect': 'parallax_slide',
        'accentHex': '#C2410C',
        'active': true,
      });
      _selectedIdx = list.length - 1;
      _loadCurrentIntoControllers();
    });
  }

  void _removeSelectedSlide() {
    if (_isCategoriesMode) return;
    final list = _currentItems;
    if (list.length <= 1) return;
    setState(() {
      list.removeAt(_selectedIdx.clamp(0, list.length - 1));
      _selectedIdx = (_selectedIdx - 1).clamp(0, list.length - 1);
      _loadCurrentIntoControllers();
    });
  }

  void _moveSelectedItem(int delta) {
    final list = _currentItems;
    final curr = _selectedIdx.clamp(0, list.length - 1);
    final next = curr + delta;
    if (next < 0 || next >= list.length) return;
    setState(() {
      final item = list.removeAt(curr);
      list.insert(next, item);
      _selectedIdx = next;
      _loadCurrentIntoControllers();
    });
  }

  Future<void> _publishCurrentSlot() async {
    setState(() => _saving = true);
    try {
      if (_isCategoriesMode) {
        await widget.dio.put<Map<String, dynamic>>(
          '/api/v1/admin/categories',
          data: {'categories': _categories},
        );
      } else {
        await widget.dio.put<Map<String, dynamic>>(
          '/api/v1/admin/banners/$_slot',
          data: {'slides': _currentItems},
        );
      }
      await widget.onPublished();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isCategoriesMode
                  ? '${_categories.length} categorias & fotos publicadas com sucesso!'
                  : '${_currentItems.length} slides publicados em "$_slot" (auto 5s)!',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Servidor API offline em localhost:8085. Inicie bin/server.dart para sincronizar.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _currentItems;
    final curr = _currentItem;
    final recW = (_spec['recommendedWidth'] as num?)?.toInt() ?? 1200;
    final recH = (_spec['recommendedHeight'] as num?)?.toInt() ?? 540;
    final ratio = recW / recH;
    final maxCount = _isCategoriesMode ? _categories.length : 5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gestor Completo de Banners & Vitrine de Categorias',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Configure os slides automáticos de 5s (Acesso Inicial, Home e Ofertas) e as fotos dos 12 corredores. O app sincroniza ao abrir.',
          style: TextStyle(color: Color(0xFF475569)),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final tab in const [
              ('onboarding', LucideIcons.sparkles, 'Acesso Inicial'),
              ('home', LucideIcons.house, 'Home'),
              ('offers', LucideIcons.tag, 'Ofertas'),
              ('categories', LucideIcons.layoutGrid, 'Categorias'),
            ])
              ChoiceChip(
                avatar: Icon(
                  tab.$2,
                  size: 16,
                  color: _slot == tab.$1 ? Colors.white : const Color(0xFF0F4C3A),
                ),
                label: Text(tab.$3),
                selected: _slot == tab.$1,
                selectedColor: const Color(0xFF0F4C3A),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _slot == tab.$1 ? Colors.white : const Color(0xFF0F172A),
                ),
                onSelected: (_) {
                  setState(() {
                    _slot = tab.$1;
                    _selectedIdx = 0;
                    _loadCurrentIntoControllers();
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        // Exact Dimension Spec Indicator Card
        Card(
          color: const Color(0xFFFFF7ED),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  LucideIcons.ruler,
                  color: Color(0xFFC2410C),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isCategoriesMode
                            ? 'Dimensão recomendada: $recW × $recH px  •  Proporção ${_spec['aspectRatio']}  •  ${_categories.length} corredores ativos (Carrossel Auto 5s)'
                            : 'Dimensão exata recomendada: $recW × $recH px  •  Proporção ${_spec['aspectRatio']}  •  Máximo 5 slides (${items.length}/5 em uso)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF9A3412),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_spec['formats']}. ${_spec['safeAreaHint']}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF7C2D12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text(
                      _isCategoriesMode
                          ? 'Corredores configuráveis (${items.length})'
                          : 'Slides configurados (${items.length}/$maxCount)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (!_isCategoriesMode)
                      OutlinedButton.icon(
                        onPressed: items.length >= 5 ? null : _addSlide,
                        icon: const Icon(LucideIcons.plus, size: 16),
                        label: Text(
                          items.length >= 5
                              ? 'Limite de 5 slides atingido'
                              : 'Adicionar slide',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      ChoiceChip(
                        label: Text(
                          _isCategoriesMode
                              ? '${i + 1}. ${(items[i]['name'] as String? ?? '')}'
                              : 'Slide ${i + 1}: ${(items[i]['title'] as String? ?? '').split(' ').take(3).join(' ')}',
                        ),
                        selected: i == _selectedIdx,
                        onSelected: (_) {
                          setState(() {
                            _selectedIdx = i;
                            _loadCurrentIntoControllers();
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Pré-visualização proporcional no aplicativo',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _isCategoriesMode ? 360 : 560,
                  ),
                  child: AspectRatio(
                    aspectRatio: ratio,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _PreviewBannerImage(
                            source: ((_isCategoriesMode
                                        ? curr['image']
                                        : curr['imageUrl'])
                                    as String?) ??
                                '',
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: _isCategoriesMode
                                    ? LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          const Color(0xFF0F172A)
                                              .withValues(alpha: 0.85),
                                        ],
                                      )
                                    : LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [
                                          const Color(0xFF0F172A)
                                              .withValues(alpha: 0.92),
                                          const Color(0xFF0F172A)
                                              .withValues(alpha: 0.65),
                                          const Color(0xFF0F172A)
                                              .withValues(alpha: 0.12),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                          if (_isCategoriesMode)
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 14,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (curr['name'] as String?) ?? '',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    (curr['subtitle'] as String?) ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.85),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.fromLTRB(22, 18, 160, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFC2410C),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          (curr['badge'] as String?) ?? '',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        (curr['title'] as String?) ?? '',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        (curr['subtitle'] as String?) ?? '',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.85),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      (curr['ctaLabel'] as String?) ??
                                          'Conferir',
                                      style: const TextStyle(
                                        color: Color(0xFF0F172A),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${_selectedIdx + 1}/${items.length} • $recW×$recH px',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _handlePickFile,
                      icon: const Icon(LucideIcons.upload, size: 17),
                      label: Text('Enviar imagem ($recW×$recH px)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _selectedIdx <= 0
                          ? null
                          : () => _moveSelectedItem(-1),
                      icon: const Icon(LucideIcons.arrowLeft, size: 15),
                      label: const Text('Mover antes'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _selectedIdx >= items.length - 1
                          ? null
                          : () => _moveSelectedItem(1),
                      icon: const Icon(LucideIcons.arrowRight, size: 15),
                      label: const Text('Mover depois'),
                    ),
                    if (!_isCategoriesMode && items.length > 1)
                      TextButton.icon(
                        onPressed: _removeSelectedSlide,
                        icon: const Icon(
                          LucideIcons.trash2,
                          size: 16,
                          color: Color(0xFFB91C1C),
                        ),
                        label: const Text(
                          'Remover slide',
                          style: TextStyle(color: Color(0xFFB91C1C)),
                        ),
                      ),
                  ],
                ),
                if (_uploadFeedback != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _uploadFeedback!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _imageCtrl,
                  onChanged: (v) => _updateField(
                    _isCategoriesMode ? 'image' : 'imageUrl',
                    v.trim(),
                  ),
                  decoration: InputDecoration(
                    labelText:
                        'URL da imagem, Asset ou Base64 (Ideal: $recW×$recH px)',
                    hintText: 'https://... ou assets/images/...',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in _presetAssets.entries)
                      ActionChip(
                        avatar: const Icon(LucideIcons.image, size: 14),
                        label: Text(entry.key, style: const TextStyle(fontSize: 12)),
                        onPressed: () {
                          _imageCtrl.text = entry.value;
                          _updateField(
                            _isCategoriesMode ? 'image' : 'imageUrl',
                            entry.value,
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_isCategoriesMode) ...[
                  TextField(
                    controller: _titleCtrl,
                    onChanged: (v) => _updateField('name', v),
                    decoration: const InputDecoration(
                      labelText: 'Nome visível da categoria / corredor',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _subtitleCtrl,
                    onChanged: (v) => _updateField('subtitle', v),
                    decoration: const InputDecoration(
                      labelText: 'Subtítulo no carrossel da Home',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ] else ...[
                  LayoutBuilder(
                    builder: (context, formConstraints) {
                      final badgeField = TextField(
                        controller: _badgeCtrl,
                        onChanged: (v) => _updateField('badge', v),
                        decoration: const InputDecoration(
                          labelText: 'Selo / Etiqueta',
                          border: OutlineInputBorder(),
                        ),
                      );
                      final transitionField = DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _transitionOptions.containsKey(
                          curr['transitionEffect'],
                        )
                            ? curr['transitionEffect'] as String
                            : 'parallax_slide',
                        decoration: const InputDecoration(
                          labelText: 'Efeito de transição do slide',
                          border: OutlineInputBorder(),
                        ),
                        items: _transitionOptions.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(
                                  e.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) _updateField('transitionEffect', v);
                        },
                      );
                      if (formConstraints.maxWidth < 600) {
                        return Column(
                          children: [
                            badgeField,
                            const SizedBox(height: 12),
                            transitionField,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: badgeField),
                          const SizedBox(width: 12),
                          Expanded(child: transitionField),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _titleCtrl,
                    onChanged: (v) => _updateField('title', v),
                    decoration: const InputDecoration(
                      labelText: 'Título principal do banner',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _subtitleCtrl,
                    onChanged: (v) => _updateField('subtitle', v),
                    decoration: const InputDecoration(
                      labelText: 'Subtítulo explicativo',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, formConstraints) {
                      final ctaField = TextField(
                        controller: _ctaCtrl,
                        onChanged: (v) => _updateField('ctaLabel', v),
                        decoration: const InputDecoration(
                          labelText: 'Texto do botão (CTA)',
                          border: OutlineInputBorder(),
                        ),
                      );
                      final routeField = DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue:
                            _routeOptions.containsKey(curr['routeTarget'])
                                ? curr['routeTarget'] as String
                                : '/offers',
                        decoration: const InputDecoration(
                          labelText: 'Destino ao tocar no banner',
                          border: OutlineInputBorder(),
                        ),
                        items: _routeOptions.entries
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.key,
                                child: Text(
                                  e.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) _updateField('routeTarget', v);
                        },
                      );
                      if (formConstraints.maxWidth < 600) {
                        return Column(
                          children: [
                            ctaField,
                            const SizedBox(height: 12),
                            routeField,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: ctaField),
                          const SizedBox(width: 12),
                          Expanded(child: routeField),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _saving ? null : _publishCurrentSlot,
                  icon: const Icon(LucideIcons.cloudUpload, size: 18),
                  label: Text(
                    _saving
                        ? 'Publicando...'
                        : (_isCategoriesMode
                            ? 'Publicar ${items.length} Categorias no App'
                            : 'Publicar Slides de "$_slot" (${items.length}/5)'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static final List<Map<String, dynamic>> _fallbackOnboarding = [
    {
      'id': 'onb_slide_1',
      'slot': 'onboarding',
      'badge': 'Assistente IA SuperRap',
      'title': 'Sua próxima compra quase pronta.',
      'subtitle':
          'Aprendemos seus hábitos e avisamos na hora certa de repor.',
      'ctaLabel': 'Explorar loja',
      'routeTarget': '/home',
      'imageUrl': 'assets/images/editorial/onboarding_bag.jpg',
      'transitionEffect': 'parallax_slide',
      'active': true,
    },
    {
      'id': 'onb_slide_2',
      'slot': 'onboarding',
      'badge': 'Economia transparente',
      'title': 'Ofertas que importam para sua casa.',
      'subtitle':
          'Somente descontos úteis nos corredores que você já consome.',
      'ctaLabel': 'Ver ofertas',
      'routeTarget': '/offers',
      'imageUrl': 'assets/images/editorial/home_banner_01.jpg',
      'transitionEffect': 'zoom_fade',
      'active': true,
    },
  ];

  static final List<Map<String, dynamic>> _fallbackHome = [
    {
      'id': 'home_slide_1',
      'slot': 'home',
      'badge': 'SuperRap IA • Sua cesta pronta',
      'title': 'Seu supermercado entende o que você precisa.',
      'subtitle':
          'Aprendemos seu ritmo de compra e deixamos sua lista quase pronta em 1 toque.',
      'ctaLabel': 'Sua próxima compra',
      'routeTarget': '/next-purchase',
      'imageUrl': 'assets/images/editorial/home_banner_01.jpg',
      'transitionEffect': 'parallax_slide',
      'active': true,
    },
    {
      'id': 'home_slide_2',
      'slot': 'home',
      'badge': 'Controle total • Zero surpresa',
      'title': 'Ofertas que fazem sentido para a sua casa.',
      'subtitle':
          'Sugestões de economia, estoque real na loja e nada cobrado sem seu aval.',
      'ctaLabel': 'Explorar ofertas',
      'routeTarget': '/offers',
      'imageUrl': 'assets/images/editorial/home_banner_02.jpg',
      'transitionEffect': 'zoom_fade',
      'active': true,
    },
    {
      'id': 'home_slide_3',
      'slot': 'home',
      'badge': 'Compra em família • ~40 min',
      'title': 'Listas compartilhadas e retirada sem filas.',
      'subtitle':
          'Organize a reposição da semana em grupo e retire ou receba em ~40 minutos.',
      'ctaLabel': 'Abrir minhas listas',
      'routeTarget': '/lists',
      'imageUrl': 'assets/images/editorial/home_banner_03.jpg',
      'transitionEffect': 'soft_curtain',
      'active': true,
    },
    {
      'id': 'home_slide_4',
      'slot': 'home',
      'badge': 'SmartRank • Trocas inteligentes',
      'title': 'Economize comparando marcas equivalentes.',
      'subtitle':
          'Nosso algoritmo encontra trocas mais econômicas para sua cesta habitual.',
      'ctaLabel': 'Ver economia',
      'routeTarget': '/smart-savings',
      'imageUrl': 'assets/images/editorial/home_banner_04.jpg',
      'transitionEffect': 'parallax_slide',
      'active': true,
    },
    {
      'id': 'home_slide_5',
      'slot': 'home',
      'badge': 'Assistente IA • OpenRouter 24h',
      'title': 'Monte sua lista por texto em segundos.',
      'subtitle':
          'Peça receitas ao assistente e leve os itens faltantes direto para a sacola.',
      'ctaLabel': 'Conversar com IA',
      'routeTarget': '/assistant',
      'imageUrl': 'assets/images/editorial/home_banner_05.jpg',
      'transitionEffect': 'zoom_fade',
      'active': true,
    },
  ];

  static final List<Map<String, dynamic>> _fallbackOffers = [
    {
      'id': 'offers_slide_1',
      'slot': 'offers',
      'badge': 'Economia real verificada',
      'title': 'Ofertas que combinam com a sua cesta.',
      'subtitle':
          'Somente itens vigentes e com estoque confirmado nesta unidade.',
      'ctaLabel': 'Ver melhores descontos',
      'routeTarget': '/offers',
      'imageUrl': 'assets/images/editorial/offers_banner_01.jpg',
      'transitionEffect': 'parallax_slide',
      'active': true,
    },
  ];

  static final List<Map<String, dynamic>> _fallbackCategories = [
    {
      'id': 'hortifruti',
      'name': 'Hortifruti',
      'image': 'assets/images/categories/cat_hortifruti.jpg',
      'subtitle': 'Frutas, folhas e colheita fresca',
    },
    {
      'id': 'acougue',
      'name': 'Açougue',
      'image': 'assets/images/categories/cat_acougue.jpg',
      'subtitle': 'Cortes selecionados e frescor',
    },
    {
      'id': 'padaria',
      'name': 'Padaria',
      'image': 'assets/images/categories/cat_padaria.jpg',
      'subtitle': 'Pães quentes, fermentação natural',
    },
    {
      'id': 'mercearia',
      'name': 'Mercearia',
      'image': 'assets/images/categories/cat_mercearia.jpg',
      'subtitle': 'Despensa completa do dia a dia',
    },
    {
      'id': 'bebidas',
      'name': 'Bebidas',
      'image': 'assets/images/categories/cat_bebidas.jpg',
      'subtitle': 'Cafés, sucos, águas e geladas',
    },
    {
      'id': 'laticinios',
      'name': 'Laticínios',
      'image': 'assets/images/categories/cat_laticinios.jpg',
      'subtitle': 'Leites, iogurtes e queijos frescos',
    },
    {
      'id': 'higiene',
      'name': 'Higiene',
      'image': 'assets/images/categories/cat_higiene.jpg',
      'subtitle': 'Cuidados diários para toda família',
    },
    {
      'id': 'limpeza',
      'name': 'Limpeza',
      'image': 'assets/images/categories/cat_limpeza.jpg',
      'subtitle': 'Casa brilhando e alto rendimento',
    },
    {
      'id': 'congelados',
      'name': 'Congelados',
      'image': 'assets/images/categories/cat_congelados.jpg',
      'subtitle': 'Praticidade rápida no freezer',
    },
    {
      'id': 'pet',
      'name': 'Pet Shop',
      'image': 'assets/images/categories/cat_pet.jpg',
      'subtitle': 'Nutrição e carinho para seu pet',
    },
    {
      'id': 'cuidados',
      'name': 'Cuidados pessoais',
      'image': 'assets/images/categories/cat_cuidados.jpg',
      'subtitle': 'Bem-estar, pele e proteção',
    },
    {
      'id': 'saudavel',
      'name': 'Mercearia saudável',
      'image': 'assets/images/categories/cat_saudavel.jpg',
      'subtitle': 'Opções leves e saudáveis',
    },
  ];
}

class _PreviewBannerImage extends StatelessWidget {
  const _PreviewBannerImage({required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image')) {
      final comma = source.indexOf(',');
      if (comma > 0) {
        try {
          final Uint8List bytes = base64Decode(source.substring(comma + 1));
          return Image.memory(bytes, fit: BoxFit.cover);
        } catch (_) {}
      }
    }
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return Image.network(
        source,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ),
      ),
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.image, color: Colors.white54, size: 36),
              const SizedBox(height: 6),
              Text(
                source.split('/').last,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
