import 'package:material_ui/material_ui.dart';

class Responsive {
  static bool isMobile(BuildContext c) => MediaQuery.of(c).size.width < 600;
  static bool isTablet(BuildContext c) => MediaQuery.of(c).size.width >= 600 && MediaQuery.of(c).size.width < 900;
  static bool isDesktop(BuildContext c) => MediaQuery.of(c).size.width >= 900;

  static double contentWidth(BuildContext c) {
    final w = MediaQuery.of(c).size.width;
    if (w >= 1200) return 1100;
    if (w >= 900) return 860;
    return w;
  }
}

class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  const ResponsiveContainer({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: Responsive.contentWidth(context)),
        child: child,
      ),
    );
  }
}
