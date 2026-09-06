import 'package:flutter/material.dart';

/// Keeps branch navigators mounted while retargeting each opacity from its
/// current value. Inactive branches cannot receive input, focus or semantics.
class TabCrossfade extends StatefulWidget {
  const TabCrossfade({super.key, required this.index, required this.children});
  final int index;
  final List<Widget> children;

  @override
  State<TabCrossfade> createState() => _TabCrossfadeState();
}

class _TabCrossfadeState extends State<TabCrossfade>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers = List.generate(
    widget.children.length,
    (index) =>
        AnimationController(vsync: this, value: index == widget.index ? 1 : 0),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _retarget();
  }

  @override
  void didUpdateWidget(TabCrossfade oldWidget) {
    super.didUpdateWidget(oldWidget);
    _retarget();
  }

  void _retarget() {
    final media = MediaQuery.of(context);
    final duration = Duration(
      milliseconds: media.accessibleNavigation ? 80 : 180,
    );
    for (var index = 0; index < _controllers.length; index++) {
      final target = index == widget.index ? 1.0 : 0.0;
      if (media.disableAnimations) {
        _controllers[index].value = target;
      } else {
        _controllers[index].animateTo(
          target,
          duration: duration,
          curve: const Cubic(0.23, 1, 0.32, 1),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: List.generate(widget.children.length, (index) {
      final active = index == widget.index;
      return AnimatedBuilder(
        animation: _controllers[index],
        child: ExcludeFocus(
          excluding: !active,
          child: ExcludeSemantics(
            excluding: !active,
            child: IgnorePointer(
              ignoring: !active,
              child: TickerMode(enabled: active, child: widget.children[index]),
            ),
          ),
        ),
        builder: (context, child) => Offstage(
          offstage: !active && _controllers[index].value == 0,
          child: FadeTransition(opacity: _controllers[index], child: child),
        ),
      );
    }),
  );
}
