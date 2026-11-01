import 'package:flutter/material.dart';

/// Fades and slides its child in shortly after being built. Since list
/// items are built lazily as they scroll into view, this gives the same
/// "content animates in as you scroll" feel as the website's
/// IntersectionObserver-based .reveal/.reveal-card system — REVA's
/// equivalent for app-side parity.
class RevealOnScroll extends StatefulWidget {
  const RevealOnScroll({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<RevealOnScroll> createState() => _RevealOnScrollState();
}

class _RevealOnScrollState extends State<RevealOnScroll> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.06),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
