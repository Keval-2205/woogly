import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Small SVG logo, kept in code so no asset entry is needed in pubspec.yaml.
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 72});

  static const _svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
  <circle cx="32" cy="32" r="32" fill="#146b70"/>
  <circle cx="32" cy="24" r="10" fill="#ffffff"/>
  <path d="M14 50c2-11 10-15 18-15s16 4 18 15z" fill="#ffffff"/>
</svg>''';

  @override
  Widget build(BuildContext context) =>
      Center(child: SvgPicture.string(_svg, width: size, height: size));
}
