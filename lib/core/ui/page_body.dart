import 'package:material_ui/material_ui.dart';

/// The page column on a tablet.
///
/// A phone lays one column out at the full width, which is right at 390 points
/// and wrong at 1032: lines get long, cards get wide, and the screen reads like
/// a phone layout pulled apart. On a wide viewport the content keeps a readable
/// column and is centred (1100 points; reading pages hold a narrower 720 inside it), with the page's own background either side. Below
/// [maxWidth] nothing changes, so the phone layout is untouched.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.maxWidth = 1100});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= maxWidth) return child;
        return ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
