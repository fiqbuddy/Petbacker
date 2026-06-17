enum MarkerStyle { dot, cat, dog }

extension MarkerStyleExt on MarkerStyle {
  String get label => switch (this) {
        MarkerStyle.dot => '🔵 Dot',
        MarkerStyle.cat => '🐱 Cat',
        MarkerStyle.dog => '🐶 Dog',
      };

  String get emoji => switch (this) {
        MarkerStyle.dot => '📍',
        MarkerStyle.cat => '🐱',
        MarkerStyle.dog => '🐶',
      };
}
