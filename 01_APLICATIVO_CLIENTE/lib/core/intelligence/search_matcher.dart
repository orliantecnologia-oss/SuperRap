import 'dart:math' as math;

import '../../features/auth/domain/app_models.dart';

/// Typo-tolerant and synonym-aware catalog search (Tela 08).
class SmartSearchMatcher {
  const SmartSearchMatcher._();

  static const Map<String, List<String>> _synonyms = {
    'leite': ['laticinio', 'lacteos', 'uht', 'integral', 'zero lactose'],
    'cafe': ['cafeteira', 'torrado', 'moido', 'expresso'],
    'sabao': ['lava roupas', 'lava-roupas', 'detergente', 'limpeza'],
    'pao': ['padaria', 'forma', 'integral', 'bisnaguinha'],
    'fruta': ['banana', 'hortifruti'],
    'oleo': ['azeite', 'oliva'],
  };

  static List<GroceryProduct> search(
    List<GroceryProduct> catalog,
    String query,
  ) {
    final q = _normalize(query);
    if (q.isEmpty) return catalog;

    final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final expandedTokens = <String>{...tokens};
    for (final t in tokens) {
      _synonyms.forEach((key, syns) {
        if (t == key || syns.contains(t) || _levenshtein(t, key) <= 1) {
          expandedTokens.add(key);
          expandedTokens.addAll(syns);
        }
      });
    }

    final scored = <(GroceryProduct, int)>[];
    for (final p in catalog) {
      final hay = _normalize('${p.name} ${p.brand} ${p.sizeLabel} ${p.categoryId}');
      var score = 0;

      if (hay.contains(q)) score += 100;
      for (final word in hay.split(RegExp(r'\s+'))) {
        for (final tok in tokens) {
          if (word.startsWith(tok)) {
            score += 45;
          } else if (tok.length >= 4 && _levenshtein(word, tok) <= 2) {
            score += 28; // Typo tolerance (e.g. "leiti", "aroz", "cafee")
          }
        }
        for (final syn in expandedTokens) {
          if (hay.contains(syn)) score += 12;
        }
      }

      if (score > 0) scored.add((p, score));
    }

    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.map((e) => e.$1).toList();
  }

  static String _normalize(String input) {
    const withAccents = 'áàãâäéèêëíìîïóòõôöúùûüçñ';
    const clean = 'aaaaaeeeeiiiiooooouuuucn';
    var s = input.trim().toLowerCase();
    for (var i = 0; i < withAccents.length; i++) {
      s = s.replaceAll(withAccents[i], clean[i]);
    }
    return s;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final dp = List.generate(
      a.length + 1,
      (i) => List<int>.filled(b.length + 1, 0),
    );
    for (var i = 0; i <= a.length; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= b.length; j++) {
      dp[0][j] = j;
    }
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        dp[i][j] = math.min(
          math.min(dp[i - 1][j] + 1, dp[i][j - 1] + 1),
          dp[i - 1][j - 1] + cost,
        );
      }
    }
    return dp[a.length][b.length];
  }
}
