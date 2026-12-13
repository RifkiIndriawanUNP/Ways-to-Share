import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

/// `true` = navigasi bawah menyusut jadi lingkaran.
final navCollapsed = ValueNotifier<bool>(false);

const double kNavHeight = 56;
const double kNavCircle = 48;
const double kNavBottom = 16;
const double kNavCollapsedLeft = 20;

/// Gulir ke bawah: menyusut. Gulir ke atas: penuh lagi.
class NavCollapseOnScroll extends StatelessWidget {
  const NavCollapseOnScroll({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<UserScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical) {
            if (n.direction == ScrollDirection.reverse) {
              navCollapsed.value = true;
            } else if (n.direction == ScrollDirection.forward) {
              navCollapsed.value = false;
            }
          }
          return false;
        },
        child: child,
      );
}

/// Bungkus FloatingActionButton di layar tab agar ikut naik-turun.
class NavFabPadding extends StatelessWidget {
  const NavFabPadding({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: navCollapsed,
        child: child,
        builder: (_, collapsed, child) => AnimatedPadding(
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeInOutCubic,
          // Penuh: 12 di atas kapsul. Menyusut: sejajar dengan lingkaran.
          padding: EdgeInsets.only(bottom: collapsed ? 0 : 68),
          child: child,
        ),
      );
}
